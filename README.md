# Scientific Calculator

A beautiful, maintainable Flutter scientific calculator inspired by Apple's design philosophy, featuring a built-in local history server and elegant animations.

![Calculator Preview](https://img.shields.io/badge/Flutter-3.0+-blue.svg)
![Dart](https://img.shields.io/badge/Dart-3.0+-blue.svg)
![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20Android%20%7C%20Web%20%7C%20Desktop-green.svg)

## ✨ Features

### 🧮 Scientific Functions
- **Trigonometric**: sin, cos, tan with inverse functions (asin, acos, atan)
- **Logarithmic**: Natural log (ln), base-10 log, exponential functions
- **Power Functions**: Square, cube, square root, cube root, general power (x^y)
- **Advanced Operations**: Factorial, percentage, modulo, reciprocal
- **Mathematical Constants**: π (pi), e (Euler's number)
- **Memory Functions**: Store (MS), Recall (MR), Clear (MC), Add (M+)

### 🎨 Apple-Inspired Design
- **Elegant Animations**: Smooth button press animations and display transitions
- **Modern UI**: Rounded corners, subtle shadows, and premium typography
- **Dark/Light Theme**: Automatic theme switching based on system preferences
- **Haptic Feedback**: Tactile feedback for button presses and mode changes
- **Color-Coded Buttons**: Intuitive color scheme for different function types

### 📊 History Management
- **Local HTTP Server**: Built-in server running on `localhost:8080`
- **Session-Based**: History persists while app is open, clears when closed
- **Real-Time Updates**: Calculations automatically saved to history
- **REST API**: Full CRUD operations for history management
- **Visual History Panel**: Slide-out panel showing recent calculations

### 🔄 Advanced Modes
- **Inverse Mode**: Access inverse trigonometric and exponential functions
- **Angle Modes**: Switch between Radians and Degrees
- **Expression Display**: Shows current calculation expression
- **Error Handling**: Graceful error messages for invalid operations

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.0 or higher
- Dart SDK 3.0 or higher
- Compatible with iOS, Android, Web, Windows, macOS, and Linux

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/scientific-calculator.git
   cd scientific-calculator
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the application**
   ```bash
   flutter run
   ```

### Building for Production

**Android APK:**
```bash
flutter build apk --release
```

**iOS App:**
```bash
flutter build ios --release
```

**Web App:**
```bash
flutter build web --release
```

**Desktop Apps:**
```bash
# Windows
flutter build windows --release

# macOS
flutter build macos --release

# Linux
flutter build linux --release
```

## 🏗️ Architecture

### Clean Architecture Principles
The app follows a maintainable architecture with clear separation of concerns:

```
lib/
├── models/
│   ├── calculator_state.dart          # Immutable state representation
│   └── calculation_history.dart       # History data model
├── services/
│   └── history_service.dart           # HTTP server and history management
├── logic/
│   └── calculator_logic.dart          # Pure business logic functions
├── ui/
│   ├── screens/
│   │   └── calculator_screen.dart     # Main screen with state management
│   ├── widgets/
│   │   ├── display_widget.dart        # Display and expression area
│   │   ├── button_grid.dart           # Scientific button layout
│   │   ├── calculator_button.dart     # Individual button component
│   │   └── history_panel.dart         # History overlay panel
└── main.dart                          # App entry point
```

### Key Design Patterns
- **Immutable State**: All state changes return new instances
- **Pure Functions**: Business logic contains no side effects
- **Single Responsibility**: Each class has one clear purpose
- **Dependency Injection**: Services injected through constructors
- **Observer Pattern**: State changes trigger UI updates

## 🌐 History Server API

The app includes a built-in HTTP server for history management:

### Base URL
```
http://localhost:8080
```

### Endpoints

#### Get History
```http
GET /history
```
**Response:**
```json
[
  {
    "expression": "sin(45) =",
    "result": "0.707107",
    "timestamp": "2024-01-15T14:30:00.000Z"
  }
]
```

#### Add Calculation
```http
POST /history
Content-Type: application/json

{
  "expression": "2 + 2 =",
  "result": "4",
  "timestamp": "2024-01-15T14:30:00.000Z"
}
```

#### Clear History
```http
DELETE /history
```

### CORS Support
The server includes CORS headers for web compatibility:
- `Access-Control-Allow-Origin: *`
- `Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS`
- `Access-Control-Allow-Headers: Content-Type`

## 🧪 Testing

### Unit Tests
```bash
flutter test
```

### Integration Tests
```bash
flutter test integration_test/
```

### Test Coverage
```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

## 🎯 Usage Examples

### Basic Calculations
- **Addition**: `2 + 3 = 5`
- **Division**: `10 ÷ 3 = 3.333333`
- **Power**: `2 ^ 8 = 256`

### Scientific Functions
- **Trigonometry**: `sin(30°) = 0.5` (in degree mode)
- **Logarithms**: `ln(e) = 1`
- **Roots**: `√16 = 4`
- **Factorial**: `5! = 120`

### Advanced Features
- **Memory**: Store `123`, recall later
- **Inverse Mode**: `INV + sin(0.5) = asin(0.5) = 30°`
- **Constants**: `π × 2 = 6.283185`

## 🎨 Customization

### Theme Customization
Modify the theme in `main.dart`:
```dart
theme: ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Colors.purple, // Change primary color
    brightness: Brightness.light,
  ),
  fontFamily: 'SF Pro Display', // Custom font
),
```

### Button Colors
Update button colors in `AppleStyleButton._getButtonColor()`:
```dart
// Custom color for operators
else if (['+', '-', '×', '÷'].contains(widget.text)) {
  return Color(0xFFYOURCOLOR); // Your custom color
}
```

### Animation Duration
Adjust animation timing in button constructor:
```dart
_animationController = AnimationController(
  duration: Duration(milliseconds: 150), // Custom duration
  vsync: this,
);
```

## 🔧 Configuration

### Server Port
Change the history server port in `HistoryService`:
```dart
static const int _port = 3000; // Custom port
```

### Display Precision
Modify number formatting in `CalculatorLogic`:
```dart
static const int maxDigits = 15; // More precision
```

### History Limit
Set maximum history entries in `HistoryService._addHistory()`:
```dart
if (_history.length >= 50) { // Custom limit
  _history.removeAt(0);
}
```

## 🚨 Troubleshooting

### Common Issues

**Issue**: History server fails to start
```bash
Error: Address already in use
```
**Solution**: Change the port number in `HistoryService._port`

**Issue**: Buttons not responsive
**Solution**: Ensure proper gesture detection and animation disposal

**Issue**: Memory functions not working
**Solution**: Check memory state management in `CalculatorLogic`

**Issue**: Dark theme not applying
**Solution**: Verify system theme detection and ThemeData configuration

### Performance Optimization
- Use `const` constructors where possible
- Dispose animation controllers properly
- Minimize widget rebuilds with proper state management

## 🤝 Contributing

We welcome contributions! Please follow these steps:

1. **Fork the repository**
2. **Create a feature branch**
   ```bash
   git checkout -b feature/amazing-feature
   ```
3. **Commit your changes**
   ```bash
   git commit -m 'Add amazing feature'
   ```
4. **Push to the branch**
   ```bash
   git push origin feature/amazing-feature
   ```
5. **Open a Pull Request**

### Coding Standards
- Follow Dart/Flutter style guidelines
- Write comprehensive tests for new features
- Document all public APIs
- Use meaningful commit messages

### Areas for Contribution
- [ ] Equation solver
- [ ] Graphing functionality
- [ ] Unit conversions
- [ ] More mathematical functions
- [ ] Accessibility improvements
- [ ] Performance optimizations

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Apple Inc.** for design inspiration
- **Flutter Team** for the amazing framework
- **Dart Team** for the powerful language
- **Mathematics Community** for function implementations

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/scientific-calculator/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/scientific-calculator/discussions)
- **Email**: your.email@example.com

## 🗺️ Roadmap

### Version 2.0 (Planned)
- [ ] Equation solver with step-by-step solutions
- [ ] 2D graphing with zoom and pan
- [ ] Matrix operations
- [ ] Complex number support
- [ ] Programming mode (binary, hex, octal)

### Version 2.1 (Future)
- [ ] 3D graphing capabilities
- [ ] Calculus functions (derivatives, integrals)
- [ ] Statistical functions
- [ ] Unit conversion system
- [ ] Voice input support

---

**Made with ❤️ and Flutter**

*For more information about Flutter development, visit [flutter.dev](https://flutter.dev)*