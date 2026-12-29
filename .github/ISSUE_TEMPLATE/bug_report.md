name: Bug report
description: Report a bug or unexpected behavior in BitTonic
labels: ["bug"]
body:
  - type: textarea
    id: description
    attributes:
      label: What happened?
      description: A clear and concise description of the bug.
    validations:
      required: true
  - type: textarea
    id: steps
    attributes:
      label: Steps to reproduce
      placeholder: |
        1. Open BitTonic Preferences
        2. Enable ...
        3. ...
    validations:
      required: true
  - type: textarea
    id: expected
    attributes:
      label: Expected behavior
    validations:
      required: true
  - type: input
    id: environment
    attributes:
      label: Environment
      description: macOS version, Mac model (Intel / Apple Silicon), external monitor or trackpad setup, BitTonic version.
      placeholder: macOS 15.2 · MacBook Pro M3 · v0.1.0
    validations:
      required: true
