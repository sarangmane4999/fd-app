# SRR FD'S — Fixed Deposit Portfolio Manager

An offline-first Fixed Deposit portfolio manager built as a Progressive Web App (PWA) with an Android WebView wrapper and Capacitor iOS build workflow.

## Features

- Portfolio summary dashboard (total principal, estimated interest, and maturity projections)
- Multi-holder tracking and filtering
- QR code generation (`qrcode.min.js`) and QR scanning (`jsqr.min.js`) for backup/import
- Local persistence using browser `localStorage`
- Android WebView app (`android/`) and GitHub Actions iOS build workflow (`.github/workflows/build-ios.yml`)

## Run Locally

Open [`index.html`](index.html) in a modern browser or serve it over a local HTTP server:

```bash
python -m http.server 8000
```

## License

MIT License — see [LICENSE](LICENSE).
