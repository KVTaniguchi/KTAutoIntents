# Contributing to KTAutoIntents

Thank you for your interest in contributing! 🎉

## Getting Started

1. **Fork** the repo and create your branch from `main`.
2. **Clone** your fork locally and open it in Xcode or your favourite editor.
3. Run the test suite to confirm a clean baseline:
   ```bash
   swift test
   ```
4. Make your changes, adding tests where appropriate.
5. Ensure all tests pass: `swift test`
6. Submit a **pull request** against the `main` branch.

## What to Contribute

| Area | Examples |
|---|---|
| 🐛 Bug fixes | Parser edge cases, LLM response handling |
| ✨ New LLM providers | Anthropic Claude, Mistral, local Ollama |
| 📚 Documentation | Better README examples, WWDC-style guides |
| 🧪 Tests | More parser fixtures, generator snapshots |
| 💡 Prompt improvements | Better system prompts for higher-quality intent code |

## Coding Style

- Follow [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/).
- Use Swift 5.10+ features where they improve clarity.
- Document all `public` APIs with doc-comments (`///`).
- Keep commits focused and atomic; write conventional commit messages.

## Reporting Bugs

Open a [GitHub Issue](../../issues/new?template=bug_report.md) and include:
- macOS and Xcode version
- Swift version (`swift --version`)
- A minimal reproducing example

## Proposing Features

Open a [GitHub Issue](../../issues/new?template=feature_request.md) with:
- Problem statement: what are you trying to do?
- Proposed solution
- Alternatives considered

## Code of Conduct

This project follows the [Contributor Covenant Code of Conduct](CODE_OF_CONDUCT.md).
All contributors are expected to uphold it.
