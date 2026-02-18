# Confined Space Entry Tracking Demo App

iOS SwiftUI prototype that digitizes confined-space permit workflows for Environmental Health and Safety teams, with Side A/Side B permit forms, hazard and atmospheric readings, and a PHP/MySQL backend for permit creation, status tracking, and review.

## Overview

This project was built as a practical prototype to move a paper-based confined-space permit process into a mobile-first workflow. The app focuses on collecting required permit data, documenting hazards, and supporting permit lifecycle updates.

## Tech Stack

- **Frontend:** SwiftUI (iOS)
- **Backend:** PHP
- **Database:** MySQL
- **API format:** JSON over HTTPS

## Features

- Request permit flow with structured Side A and Side B forms
- Hazard assessment and atmospheric reading capture by depth
- Permit submission and load/list screens
- Permit status updates (`draft`, `submitted`, `approved`, `closed`, `cancelled`)
- Basic validation (required fields and email checks)
- Backend guardrails for allowed status transitions

## Project Structure

```text
23S_ConfinedSpaceApp/
  ios/
    ConfinedSpacePrototype23S/
      ConfinedSpacePrototype23S.xcodeproj
      ConfinedSpacePrototype23S/   # Swift source + assets
  backend/
    api_bootstrap.php
    create_permit.php
    list_permits.php
    get_permit.php
    update_permit_status.php
    .env.example
```

## Running the iOS App

1. Open:
   `ios/ConfinedSpacePrototype23S/ConfinedSpacePrototype23S.xcodeproj`
2. Select the `ConfinedSpacePrototype23S` scheme.
3. Choose an iPhone simulator.
4. Build and run with `Cmd+R`.

The UI can be explored without a backend connection. Backend-dependent actions (submit/load/status updates) require deployed PHP endpoints.

## Backend Setup (Summary)

Deploy backend files from `backend/` to a PHP host and configure:

- `DB_HOST`
- `DB_USER`
- `DB_PASS`
- `DB_NAME`
- Optional: `APP_API_KEY`

## Current Status

This is a portfolio/demo prototype and not production-hardened. It demonstrates end-to-end workflow design, app architecture, and backend integration direction.
