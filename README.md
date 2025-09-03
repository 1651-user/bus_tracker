## Features

- **Interactive Map**: Displays bus stops as markers on a map, with red for non-favorite stops and yellow for favorites, using OpenStreetMap tiles.
- **Search Functionality**: Allows filtering of stops by name using a search bar and button, showing matching results in a dropdown list.
- **Favorites Management**: Enables toggling favorite status for stops with a button, persisted across app restarts using shared preferences.
- **Stop Details**: Shows a detailed card with the stop's name and ETA (time difference) when a marker is tapped.
- **Navigation Support**: Provides a "Navigate" button to open Google Maps with driving directions to the selected stop.


## Usage

### Prerequisites
- [Flutter SDK](https://flutter.dev/docs/get-started/install) installed (version 3.0.0 or higher).
- An Android emulator, iOS simulator, or physical device connected.

### Installation
1. Clone the repository:
   ```bash
   git clone https://github.com/1651-user/bus_tracker.git
   cd bus_tracker

### Install dependencies
```bash
flutter pub get
```
Ensure the assets/mock/stops.json file is present in the project directory. If not, create the assets/mock/ folder and add the JSON file with stop data

### Running the App
```bash
flutter clean
flutter run
```

