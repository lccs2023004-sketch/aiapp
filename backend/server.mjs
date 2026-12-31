import http from 'node:http';
import { GoogleGenAI } from '@google/genai';

const port = Number(process.env.PORT ?? 8787);
const ai = new GoogleGenAI({}); // Reads GEMINI_API_KEY from environment

const DEFAULT_SYSTEM_PROMPT =
  '你係「小精明」，一個醒目、簡潔、友善嘅手機 AI 助手。請用自然廣東話或用戶所用語言回覆。';

const server = http.createServer(async (req, res) => {
  if (req.method !== 'POST' || req.url !== '/api/chat') {
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Not found' }));
    return;
  }

  try {
    let raw = '';
    for await (const chunk of req) raw += chunk;

    const { systemPrompt, messages = [] } = JSON.parse(raw || '{}');
    const effectivePrompt =
      typeof systemPrompt === 'string' && systemPrompt.trim().length > 0
        ? systemPrompt.trim()
        : DEFAULT_SYSTEM_PROMPT;

    const contents = messages.map((m) => ({
      role: m.role === 'assistant' ? 'model' : 'user',
      parts: [{ text: String(m.text ?? '') }],
    }));

    const response = await ai.models.generateContent({
      model: process.env.GEMINI_MODEL ?? 'gemini-2.5-flash',
      contents,
      config: { systemInstruction: effectivePrompt },
    });

    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ reply: response.text ?? '' }));
  } catch (err) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(
      JSON.stringify({
        error: err instanceof Error ? err.message : 'Server error',
      })
    );
  }
});

server.listen(port, () => {
  console.log(`小精明 backend listening on http://localhost:${port}`);
});
