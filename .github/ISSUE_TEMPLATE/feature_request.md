name: Feature request
description: Suggest a new mascot, reminder tone, trackpad action, or developer tonic
labels: ["enhancement"]
body:
  - type: dropdown
    id: category
    attributes:
      label: Category
      options:
        - New Desk Buddy (Mascot)
        - New Reminder Tone
        - Eye-Break Feature
        - Trackpad Gesture / Action
        - New Developer Tonic Module
        - Other
    validations:
      required: true
  - type: textarea
    id: proposal
    attributes:
      label: Describe your idea
      description: What problem does this solve, and how would you like it to feel?
    validations:
      required: true
  - type: textarea
    id: alternatives
    attributes:
      label: Alternatives considered (optional)
