# DESI AI — Flutter Android + Appwrite

यह पैकेज DESI AI का विस्तारित source है: Flutter client (chat, आवाज़, PDF, AI Studio, chat history और स्थानीय Task Manager), Appwrite Auth flow, server-side multi-provider failover, provider key verification, image/video/music generation और Tavily web search के endpoints।

**यह production-ready या device-tested APK नहीं है।** DESI_AI_17 में Flutter 3.50.3 पर `flutter pub get`, `flutter analyze` (No issues found) और `flutter test` (51 passed, 0 failed) चलाए गए, यानी source अब compile होता है और analyze साफ़ है। APK build नहीं हुआ, क्योंकि उस वातावरण में Android SDK नहीं था; असली फ़ोन पर माइक, स्पीकर, camera और PDF picker की जाँच अभी बाकी है। Node.js backend test suite का परिणाम नीचे अलग दिया है।

## आपके Appwrite project में मौजूदा व्यवस्था

- Project: `DESI AI` (`desi-ai`), region `sgp`
- Function: `desi-ai-proxy` (Node 22)
- TablesDB database: `desi-ai-db` (8 tables मौजूद)
- Storage bucket: `desi-ai-media`
- Function secret-variable names: `OPENAI_API_KEY`, `GROQ_API_KEY`, `OPENROUTER_API_KEY`, `SARVAM_API_KEY`, `RUNWAYML_API_SECRET`, `ACE_MUSIC_API_KEY`, `TAVILY_API_KEY`, `BROWSER_USE_API_KEY`

Keys सिर्फ Appwrite Console → Functions → `desi-ai-proxy` → Variables में रखें। कोई key source, `.env`, Flutter build args या chat में नहीं जाती।

## API keys की असली जाँच (बिना key दिखाए)

`verify` action server पर चलता है: हर provider को उसकी अपनी key से एक असली request भेजी जाती है और सिर्फ status code, latency और message लौटता है। Response में key की value कभी नहीं आती — न ऐप में, न log में।

| Provider | जाँच | तरीका |
|---|---|---|
| OpenAI | असली | `GET /v1/models` |
| Groq | असली | `GET /openai/v1/models` |
| OpenRouter | असली | `GET /api/v1/key` |
| Sarvam | असली | छोटी TTS request (`bulbul:v3`) |
| Runway, ACE Music, Tavily, Browser Use | सिर्फ configured | इनके लिए मुफ़्त verification endpoint नहीं है |

ऐप में: ऊपर के hub icon → **API की स्थिति** स्क्रीन। वहाँ हर provider के आगे चालू / key सेट नहीं / key अस्वीकृत और HTTP status + latency दिखता है।

अगर आपको लगता है keys पहले से सही हैं, तो इसी स्क्रीन से पुष्टि हो जाएगी — और अगर किसी provider पर 401/403 आए, तो key उसी Console variable में बदलनी है।

## Voice Task Manager — नया स्थानीय implementation

- `lib/services/task_store.dart` — हर voice request के लिए `DESI-...` Order ID, request, timestamp, status, result/error, optional worker progress, event logs और download URL को SharedPreferences में सेव करता है (अधिकतम 100 tasks, प्रति task 50 logs)। Save/delete/clear क्रमबद्ध होते हैं ताकि parallel writes एक-दूसरे का data न मिटाएँ; corrupt individual row को skip किया जाता है।
- `lib/screens/tasks_screen.dart` — saved tasks की सूची, status, वास्तविक उपलब्ध होने पर progress, logs, result और download URL दिखाता है। Home AppBar के assignment icon से खुलता है।
- `lib/screens/live_screen.dart` — Live voice request को Order ID के साथ दर्ज करता है; AI का text reply `answered` है, `completed` नहीं। वास्तविक external action worker और verified artifact मिलने पर ही `completed` होना चाहिए।
- भुगतान, संदेश भेजने, deletion, publishing और deploy जैसे पहचाने गए sensitive phrases को `awaitingApproval` label मिलता है। यह सिर्फ safety label है; कोई external action execute या approve नहीं होता।
- `test/task_store_test.dart` — safety phrase classification, Order ID, JSON compatibility, parallel save और corrupt-row recovery के tests।
- `test/voice_command_test.dart` — Hindi/English/Hinglish navigation तथा cancel/stop phrase tests।
- Live screen में `तुरंत रोकें` control recording/audio playback रोकने का प्रयास करता है। Active task को `cancelled` mark किया जाता है और late AI response आगे नहीं चलाया जाता। यह OS-level wake-word/background service नहीं है।

**सीमा:** यह पहला on-device task ledger है, durable server queue / worker / cross-device sync नहीं।

## इस बार क्या जोड़ा गया

### Function (`functions/ai-proxy/index.js`)

- `verify` — असली key जाँच; केवल HTTP 2xx को healthy माना जाता है
- `transcribe` — Sarvam speech-to-text (`saaras:v4`, modes: transcribe/translate/verbatim/translit/codemix, 8 MB तक audio)
- `speak` — Sarvam text-to-speech (`bulbul:v3`, 11 भाषाएँ, male/female, mp3 base64)
- `document_text` — PDF से text (`pdf-parse`, 6 MB तक, पेज गिनती, 20,000 अक्षर तक)
- `health` — speech और document flags भी
- पुराने actions वैसे ही: `chat` (failover), `generate_image`, `generate_video`/`runway_task`, `generate_music`/`ace_task`, `web_search`

### Flutter

- `lib/screens/status_screen.dart` — असली key verification स्क्रीन
- `lib/screens/voice_screen.dart` — रिकॉर्ड → Sarvam STT → AI जवाब → Sarvam TTS प्लेबैक
- `lib/screens/documents_screen.dart` — PDF चुनें → server पर text → उस PDF से सवाल
- `lib/screens/history_screen.dart` — इस डिवाइस पर सहेजी चैट: खोलें, हटाएँ, JSON export
- `lib/services/chat_store.dart` — चैट history local storage (SharedPreferences) में
- `lib/screens/chat_screen.dart` — हर चैट अपने-आप सेव होती है, पुरानी चैट फिर खुलती है
- `lib/screens/home_screen.dart` — 5 tabs: AI Chat, Live, आवाज़, PDF, AI Studio + नई चैट/हिस्ट्री/Task Manager/status/logout
- `lib/services/ai_service.dart` — `verifyProviders`, `transcribe`, `speak`, `documentText`, `askAboutDocument`
- `.github/workflows/build-android.yml` — generated AndroidManifest में `INTERNET` और `RECORD_AUDIO` permission जोड़ने का step

### App icon

`assets/icon/desi_ai_icon.png` (1024×1024) में DESI AI का logo है। `tool/make_icons.py` उससे Android के पाँचों mipmap size (48/72/96/144/192) बना देता है। Workflow और `build.sh` दोनों इसे `flutter create` के बाद अपने-आप चलाते हैं।

### Function के local tests

`functions/ai-proxy/test/local-test.mjs` — 62 checks pass, 0 fail (PDF parser सहित, `npm install` के बाद):
