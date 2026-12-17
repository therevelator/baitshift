# BaitShift – Fishing Copilot App

A native iPhone fishing assistant app for serious anglers. Built with Swift + SwiftUI. Offline-first. Romanian primary language, English secondary.

---

## Xcode Project Setup

### 1. Create New Xcode Project
- Open Xcode → **File → New → Project**
- Choose **iOS → App**
- Set:
  - **Product Name**: BaitShift
  - **Bundle Identifier**: com.yourname.BaitShift
  - **Interface**: SwiftUI
  - **Language**: Swift
  - **Storage**: Core Data ✅ (check this)
  - **Include Tests**: optional

### 2. Add All Source Files
- Delete the auto-generated `ContentView.swift` and `Persistence.swift`
- Drag all folders from this directory into your Xcode project
- Make sure **"Copy items if needed"** and **"Create groups"** are selected
- Add all files to the **BaitShift** target

### 3. Core Data Model — No Setup Required
- **Delete** the auto-generated `.xcdatamodeld` file — the model is built **programmatically** in `Core/Data/CoreDataModel.swift`
- No binary model file is needed. `NSManagedObjectModel` is created in code at launch.
- Entity declarations are in `Core/Data/CoreDataEntities.swift`

#### Entities defined programmatically:

#### Entity: FishingSessionEntity
| Attribute | Type |
|-----------|------|
| id | UUID |
| startTime | Date |
| endTime | Date (optional) |
| targetSpecies | String |
| waterType | String |
| fishingStyle | String |
| locationName | String (optional) |
| latitude | Double |
| longitude | Double |
| notes | String (optional) |
| totalCatches | Integer 16 |
| totalBites | Integer 16 |

#### Entity: CatchEntryEntity
| Attribute | Type |
|-----------|------|
| id | UUID |
| timestamp | Date |
| species | String |
| lureUsed | String (optional) |
| lureColor | String (optional) |
| lureSize | String (optional) |
| weightKg | Double |
| lengthCm | Double |
| photoData | Binary Data (optional) |
| sessionId | UUID |
| pressure | Double |
| pressureTrend | String |
| waterType | String |
| cloudiness | Integer 16 |
| windStrength | Integer 16 |
| waterClarity | String |
| waterTemp | Double |
| notes | String (optional) |
| isPublic | Boolean |

#### Entity: PressureReadingEntity
| Attribute | Type |
|-----------|------|
| id | UUID |
| timestamp | Date |
| pressure | Double |
| sessionId | UUID (optional) |

#### Entity: WeatherInputEntity
| Attribute | Type |
|-----------|------|
| id | UUID |
| timestamp | Date |
| cloudiness | Integer 16 |
| windStrength | Integer 16 |
| waterClarity | String |
| waterTemp | Double |
| recentRain | Boolean |
| waterLevel | String |
| sessionId | UUID (optional) |

#### Entity: FavoriteSpotEntity
| Attribute | Type |
|-----------|------|
| id | UUID |
| name | String |
| latitude | Double |
| longitude | Double |
| waterType | String |
| notes | String (optional) |
| lastVisited | Date (optional) |
| catchCount | Integer 16 |

### 4. Configure Localization
- In Xcode project settings → **Info** tab → **Localizations**
- Add **Romanian (ro)** as base language (default)
- Add **English (en)** as secondary
- `Resources/ro.lproj/Localizable.strings` — Romanian (primary)
- `Resources/en.lproj/Localizable.strings` — English
- Drag both `.lproj` folders into Xcode and add to the BaitShift target

### 5. Required Capabilities & Permissions
- `Info.plist` is provided in the project root with all required permission strings in Romanian
- Add the file to your Xcode target or copy the keys into Xcode's Info tab
- Required keys: `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSMotionUsageDescription`

### 6. Required Frameworks
Add these in **Build Phases → Link Binary With Libraries**:
- `CoreMotion.framework`
- `CoreLocation.framework`
- `Vision.framework`
- `AVFoundation.framework`

### 7. Minimum Deployment Target
- **iOS 16.0+**

---

## Architecture

```
BaitShift/
├── Core/
│   ├── Models/          # Domain models + enums
│   ├── Data/            # Core Data persistence
│   ├── Sensors/         # Pressure + location hardware
│   ├── Engine/          # Rule-based recommendation engine
│   └── Services/        # Business logic services
├── Features/
│   ├── Home/            # Dashboard
│   ├── Session/         # Start + Live session
│   ├── Journal/         # Catch history
│   ├── LureScanner/     # Vision-based lure analysis
│   ├── Analytics/       # Charts + patterns
│   ├── Community/       # Catch sharing (scaffolded)
│   └── Settings/        # App preferences
├── Shared/
│   ├── Components/      # Reusable UI components
│   ├── Theme/           # Colors, typography
│   └── Extensions/      # Swift extensions
└── Resources/
    ├── ro.lproj/        # Romanian strings (primary)
    └── en.lproj/        # English strings
```

---

## Key Design Decisions

- **Offline-first**: All recommendations, pressure analysis, and session management work without internet
- **Rule-based engine**: No ML/hallucination — deterministic rules with scientific reasoning
- **Localization**: Romanian as development language, natural angling terminology
- **Core Data**: Local-only storage, ready for CloudKit sync later
- **MVVM**: Clean separation of UI and business logic

---

## License
Private — All rights reserved.
