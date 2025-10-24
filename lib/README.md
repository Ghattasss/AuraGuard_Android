# AuraGuard - Flutter App

A Flutter application with a beautiful splash screen and MVC architecture for better code organization and maintainability.

## Project Structure

```
lib/
├── main.dart                 # Application entry point
├── models/                   # Data models and business logic
├── controllers/              # Business logic and state management
├── views/                    # UI screens and pages
│   ├── splash_screen.dart    # Animated splash screen with logo
│   └── temp_screen.dart      # Temporary screen after splash
└── widgets/                  # Reusable UI components
    └── app.dart              # Main app widget with theme and routing
```

## Features

### Splash Screen
- Beautiful animated logo with fade-in and scale effects
- "AuraGuard" text with slide-up animation
- Soft green gradient background
- 3-second timer before navigation
- Responsive design for all screen sizes

### Design Elements
- **Logo**: Uses `assets/images/logowithouttext.png`
- **Font**: Poppins (via Google Fonts)
- **Colors**: Primary green (#00A651) theme
- **Background**: Soft gradient from light green to white
- **Animations**: Smooth fade-in and scale-up effects

## Architecture Components

### Models (`lib/models/`)
- Contains data models and business logic
- Pure Dart classes without Flutter dependencies
- Ready for future feature implementation

### Controllers (`lib/controllers/`)
- Manages state and business logic
- Extends `ChangeNotifier` for state management
- Acts as a bridge between models and views
- Ready for future feature implementation

### Views (`lib/views/`)
- Contains UI screens and pages
- `SplashScreen`: Animated welcome screen
- `TempScreen`: Temporary placeholder screen
- Focuses purely on presentation logic

### Widgets (`lib/widgets/`)
- Reusable UI components
- App-level configuration and theme
- Routing setup

## Dependencies

- `google_fonts: ^6.2.1` - For Poppins font
- `provider: ^6.1.2` - For state management (ready for future use)

## Assets

Assets are organized in the following structure:
```
assets/
├── images/    # Image files (including logo)
├── icons/     # Icon files
└── fonts/     # Font files
```

## Getting Started

1. Run `flutter pub get` to install dependencies
2. The app starts with a beautiful splash screen
3. After 3 seconds, it navigates to a temporary screen
4. Ready for main app feature development

## Next Steps

The app is now ready for implementing the main AuraGuard features. The MVC structure is in place and can be extended with:
- Authentication screens
- Main app functionality
- Data models and controllers
- Additional UI components
