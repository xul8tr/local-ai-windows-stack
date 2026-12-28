---
name: voice
description: Voice conversation with Goose. Uses goose-voice to listen and speak, and continues while the user keeps speaking.
---

# /voice

Use local voice conversation through the Local Voice & Phone (goose-voice) extension. Use the Live Voice button in the chat window for direct voice chat. This build operates locally through Whisper and Piper.

1. Call listen (language en, duration_sec approximately 6).
2. If speech is recognized, complete the request using the normal tools.
3. Reply briefly in chat and speak the same response through speak.
4. Call listen again. Continue while speech is detected. If silent or the user asks to stop, end and report that voice mode is stopped.
5. Do not call phone_call unless the user explicitly asks to make a call.
