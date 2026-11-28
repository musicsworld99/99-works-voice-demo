# 99 WORKS
**Every Skill Has Value** · Build for Bharat · Livelihoods and Small Business

Local workers can be hard to find, and typing a detailed request can be a barrier for Telugu speakers. This limited competition prototype turns a spoken request into editable fields and puts the confirmed need on a local demand board.

## Run locally

Install Docker Engine with Compose v2 or Docker Desktop, then run:

```sh
docker compose up --build
```

Open http://localhost:8080 on the computer running Docker. Alternatively, with Flutter 3.47.7 installed, run `flutter pub get` and `flutter run -d chrome --web-port 8080`. No sign-in or cloud credentials are required.

## Demonstrate the workflow

1. Open **Save My Need**, choose **Speak in Telugu**, and allow microphone access.
2. Say **నాకు రేపు పొలంలో పని చేయడానికి ఐదుగురు కూలీలు కావాలి.**
3. Review the transcript, **Agricultural Workers**, **5**, and tomorrow's date. Choose a synthetic demo village. Correct any field before saving.
4. Select **Confirm and save**. The entry opens in **Demand Services** and remains after a reload on the same browser and origin. If no category is selected or recognized, the request appears under **Other**.
5. When the speech engine is unavailable, type your request and choose **Extract details from text**, or complete the fields manually.

## Verification status

- Flutter analysis, automated tests, and the JavaScript Web release build passed locally. The tests exercised Telugu text extraction, user confirmation, and local persistence and read-back in Demand Services. Synthetic speech events also verified Telugu-script alternatives, recovery from interim results, and microphone permission errors.
- Live microphone recognition and Telugu spoken playback have not been verified. Docker Engine and Compose were unavailable in the verification environment, so Docker startup has not been tested.
- Judges can use the typed Telugu path without a microphone account or production credentials.

## Voice, storage and limits

- Technology: Flutter, speech_to_text, flutter_tts, shared_preferences and nginx.
- Desktop Chrome is the intended browser for the microphone demo. Use localhost or HTTPS and allow site microphone permission. Speech recognition requires browser/device support for Telugu India (`te-IN`) and may require the internet. The browser or device speech provider may process audio remotely. Use synthetic requests and avoid personal information.
- Telugu spoken confirmation depends on an installed or available Telugu voice and browser audio policies. Text confirmation is available independently.
- Extraction covers common Telugu terms for agriculture, painting, plumbing, electrical work, and carpentry, relative dates, some Telugu number words and digits. Review or correct uncertain fields. Location is a chosen demo village.
- Saved requests use browser local storage on Web and local preferences on Android. Different browsers, origins and devices have separate data. Clearing site data removes it. There is no shared database, account, real contact action, payment, advertising or production backend.
- This is a limited competition prototype. See [copyright and third-party notices](COPYRIGHT.md).

