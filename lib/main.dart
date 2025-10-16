import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:io';

void main() {
  runApp(CalculatorApp());
}

class CalculatorApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scientific Calculator',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        fontFamily: 'SF Pro Display',
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        fontFamily: 'SF Pro Display',
      ),
      home: CalculatorScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// Models
class CalculationHistory {
  final String expression;
  final String result;
  final DateTime timestamp;

  CalculationHistory({
    required this.expression,
    required this.result,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'expression': expression,
      'result': result,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory CalculationHistory.fromJson(Map<String, dynamic> json) {
    return CalculationHistory(
      expression: json['expression'],
      result: json['result'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class CalculatorState {
  final String display;
  final String expression;
  final double? firstOperand;
  final String? operator;
  final bool waitingForOperand;
  final bool hasError;
  final bool isInverseModeEnabled;
  final bool isRadianMode;
  final List<double> memory;
  final List<CalculationHistory> history;

  const CalculatorState({
    this.display = '0',
    this.expression = '',
    this.firstOperand,
    this.operator,
    this.waitingForOperand = false,
    this.hasError = false,
    this.isInverseModeEnabled = false,
    this.isRadianMode = true,
    this.memory = const [],
    this.history = const [],
  });

  CalculatorState copyWith({
    String? display,
    String? expression,
    double? firstOperand,
    String? operator,
    bool? waitingForOperand,
    bool? hasError,
    bool? isInverseModeEnabled,
    bool? isRadianMode,
    List<double>? memory,
    List<CalculationHistory>? history,
    bool clearFirstOperand = false,
    bool clearOperator = false,
  }) {
    return CalculatorState(
      display: display ?? this.display,
      expression: expression ?? this.expression,
      firstOperand: clearFirstOperand ? null : (firstOperand ?? this.firstOperand),
      operator: clearOperator ? null : (operator ?? this.operator),
      waitingForOperand: waitingForOperand ?? this.waitingForOperand,
      hasError: hasError ?? this.hasError,
      isInverseModeEnabled: isInverseModeEnabled ?? this.isInverseModeEnabled,
      isRadianMode: isRadianMode ?? this.isRadianMode,
      memory: memory ?? this.memory,
      history: history ?? this.history,
    );
  }
}

// History Service
class HistoryService {
  static HttpServer? _server;
  static List<CalculationHistory> _history = [];
  static const int _port = 8080;

  static Future<void> startServer() async {
    try {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
      print('History server started on http://localhost:$_port');
      
      _server!.listen((HttpRequest request) {
        _handleRequest(request);
      });
    } catch (e) {
      print('Failed to start server: $e');
    }
  }

  static void _handleRequest(HttpRequest request) {
    final response = request.response;
    
    // Add CORS headers
    response.headers.add('Access-Control-Allow-Origin', '*');
    response.headers.add('Access-Control-Allow-Methods', 'GET, POST, DELETE, OPTIONS');
    response.headers.add('Access-Control-Allow-Headers', 'Content-Type');

    if (request.method == 'OPTIONS') {
      response.statusCode = 200;
      response.close();
      return;
    }

    switch (request.method) {
      case 'GET':
        if (request.uri.path == '/history') {
          _getHistory(response);
        } else {
          _sendNotFound(response);
        }
        break;
      case 'POST':
        if (request.uri.path == '/history') {
          _addHistory(request, response);
        } else {
          _sendNotFound(response);
        }
        break;
      case 'DELETE':
        if (request.uri.path == '/history') {
          _clearHistory(response);
        } else {
          _sendNotFound(response);
        }
        break;
      default:
        _sendNotFound(response);
    }
  }

  static void _getHistory(HttpResponse response) {
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(_history.map((h) => h.toJson()).toList()));
    response.close();
  }

  static void _addHistory(HttpRequest request, HttpResponse response) {
    request.transform(utf8.decoder as StreamTransformer<Uint8List, dynamic>).listen((String body) {
      try {
        final data = jsonDecode(body);
        final history = CalculationHistory.fromJson(data);
        _history.add(history);
        
        response.headers.contentType = ContentType.json;
        response.statusCode = 201;
        response.write(jsonEncode({'success': true}));
        response.close();
      } catch (e) {
        response.statusCode = 400;
        response.write(jsonEncode({'error': 'Invalid JSON'}));
        response.close();
      }
    } as void Function(dynamic event)?);
  }

  static void _clearHistory(HttpResponse response) {
    _history.clear();
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode({'success': true}));
    response.close();
  }

  static void _sendNotFound(HttpResponse response) {
    response.statusCode = 404;
    response.write('Not Found');
    response.close();
  }

  static Future<void> stopServer() async {
    await _server?.close();
    _server = null;
    _history.clear();
    print('History server stopped');
  }

  static Future<void> saveToHistory(String expression, String result) async {
    final history = CalculationHistory(
      expression: expression,
      result: result,
      timestamp: DateTime.now(),
    );
    _history.add(history);
  }

  static List<CalculationHistory> getHistory() {
    return List.from(_history);
  }

  static void clearHistory() {
    _history.clear();
  }
}

// Business Logic (same as before but with history integration)
class CalculatorLogic {
  static const int maxDigits = 12;
  
  static CalculatorState inputDigit(CalculatorState state, String digit) {
    if (state.hasError) {
      return _resetState(state).copyWith(display: digit, expression: digit);
    }

    if (state.waitingForOperand) {
      return state.copyWith(
        display: digit,
        expression: state.expression + digit,
        waitingForOperand: false,
      );
    }

    String newDisplay = state.display == '0' ? digit : state.display + digit;
    String newExpression = state.expression + digit;
    
    if (newDisplay.replaceAll('.', '').replaceAll('-', '').length > maxDigits) {
      return state;
    }

    return state.copyWith(display: newDisplay, expression: newExpression);
  }

  static CalculatorState inputDecimal(CalculatorState state) {
    if (state.hasError) {
      return _resetState(state).copyWith(display: '0.', expression: '0.');
    }

    if (state.waitingForOperand) {
      return state.copyWith(
        display: '0.',
        expression: state.expression + '0.',
        waitingForOperand: false,
      );
    }

    if (state.display.contains('.')) {
      return state;
    }

    return state.copyWith(
      display: state.display + '.',
      expression: state.expression + '.',
    );
  }

  static CalculatorState clear(CalculatorState state) {
    return _resetState(state);
  }

  static CalculatorState allClear(CalculatorState state) {
    HistoryService.clearHistory();
    return CalculatorState(
      isRadianMode: state.isRadianMode,
      memory: state.memory,
    );
  }

  static CalculatorState inputOperator(CalculatorState state, String nextOperator) {
    if (state.hasError) {
      return state;
    }

    double inputValue = double.tryParse(state.display) ?? 0;
    String operatorSymbol = _getOperatorSymbol(nextOperator);

    if (state.firstOperand == null) {
      return state.copyWith(
        firstOperand: inputValue,
        operator: nextOperator,
        expression: state.expression + ' $operatorSymbol ',
        waitingForOperand: true,
      );
    }

    if (state.operator != null && !state.waitingForOperand) {
      CalculatorState result = _performCalculation(state);
      if (result.hasError) {
        return result;
      }

      return result.copyWith(
        operator: nextOperator,
        expression: result.display + ' $operatorSymbol ',
        waitingForOperand: true,
      );
    }

    return state.copyWith(
      operator: nextOperator,
      expression: state.expression + ' $operatorSymbol ',
      waitingForOperand: true,
    );
  }

  static Future<CalculatorState> calculate(CalculatorState state) async {
    if (state.hasError || state.operator == null || state.firstOperand == null) {
      return state;
    }

    if (state.waitingForOperand) {
      return state;
    }

    CalculatorState result = _performCalculation(state);
    
    if (!result.hasError) {
      // Save to history
      await HistoryService.saveToHistory(
        state.expression + ' =',
        result.display,
      );
    }

    return result.copyWith(
      expression: '',
      history: HistoryService.getHistory(),
    );
  }

  static Future<CalculatorState> performFunction(CalculatorState state, String function) async {
    if (state.hasError) {
      return state;
    }

    double inputValue = double.tryParse(state.display) ?? 0;
    double result;
    String functionExpression = _getFunctionExpression(function, inputValue, state.isInverseModeEnabled);

    try {
      switch (function) {
        // Trigonometric functions
        case 'sin':
          result = state.isInverseModeEnabled 
            ? _toDegrees(math.asin(inputValue), state.isRadianMode)
            : math.sin(_toRadians(inputValue, state.isRadianMode));
          break;
        case 'cos':
          result = state.isInverseModeEnabled 
            ? _toDegrees(math.acos(inputValue), state.isRadianMode)
            : math.cos(_toRadians(inputValue, state.isRadianMode));
          break;
        case 'tan':
          result = state.isInverseModeEnabled 
            ? _toDegrees(math.atan(inputValue), state.isRadianMode)
            : math.tan(_toRadians(inputValue, state.isRadianMode));
          break;
        
        // Logarithmic functions
        case 'ln':
          if (inputValue <= 0 && !state.isInverseModeEnabled) throw Exception('Invalid input');
          result = state.isInverseModeEnabled ? math.exp(inputValue) : math.log(inputValue);
          break;
        case 'log':
          if (inputValue <= 0 && !state.isInverseModeEnabled) throw Exception('Invalid input');
          result = state.isInverseModeEnabled 
            ? math.pow(10, inputValue).toDouble() 
            : math.log(inputValue) / math.ln10;
          break;
        
        // Power functions
        case 'x²':
          result = state.isInverseModeEnabled ? math.sqrt(inputValue) : inputValue * inputValue;
          break;
        case 'x³':
          result = state.isInverseModeEnabled 
            ? math.pow(inputValue, 1/3).toDouble() 
            : inputValue * inputValue * inputValue;
          break;
        case '√':
          if (inputValue < 0) throw Exception('Invalid input');
          result = state.isInverseModeEnabled ? inputValue * inputValue : math.sqrt(inputValue);
          break;
        case '∛':
          result = state.isInverseModeEnabled 
            ? inputValue * inputValue * inputValue 
            : math.pow(inputValue, 1/3).toDouble();
          break;
        
        // Other functions
        case '1/x':
          if (inputValue == 0) throw Exception('Cannot divide by zero');
          result = 1 / inputValue;
          break;
        case '!':
          if (inputValue < 0 || inputValue != inputValue.toInt() || inputValue > 170) {
            throw Exception('Invalid input for factorial');
          }
          result = _factorial(inputValue.toInt()).toDouble();
          break;
        case '%':
          result = inputValue / 100;
          break;
        case '+/-':
          result = -inputValue;
          break;
        
        // Constants
        case 'π':
          result = math.pi;
          functionExpression = 'π';
          break;
        case 'e':
          result = math.e;
          functionExpression = 'e';
          break;
        
        default:
          return state;
      }

      String displayResult = _formatResult(result);
      
      // Save to history for functions
      if (!['π', 'e'].contains(function)) {
        await HistoryService.saveToHistory(
          functionExpression,
          displayResult,
        );
      }

      return state.copyWith(
        display: displayResult,
        expression: '',
        waitingForOperand: true,
        history: HistoryService.getHistory(),
      );
    } catch (e) {
      return state.copyWith(
        display: 'Error',
        hasError: true,
      );
    }
  }

  // Helper methods remain the same...
  static String _getOperatorSymbol(String operator) {
    switch (operator) {
      case '+': return '+';
      case '-': return '−';
      case '×': return '×';
      case '÷': return '÷';
      case '^': return '^';
      case 'mod': return 'mod';
      default: return operator;
    }
  }

  static String _getFunctionExpression(String function, double value, bool isInverse) {
    String valueStr = _formatResult(value);
    if (isInverse) {
      switch (function) {
        case 'sin': return 'asin($valueStr)';
        case 'cos': return 'acos($valueStr)';
        case 'tan': return 'atan($valueStr)';
        case 'ln': return 'e^($valueStr)';
        case 'log': return '10^($valueStr)';
        case 'x²': return '√($valueStr)';
        case '√': return '($valueStr)²';
        case '∛': return '($valueStr)³';
        default: return '$function($valueStr)';
      }
    } else {
      return '$function($valueStr)';
    }
  }

  static CalculatorState toggleInverse(CalculatorState state) {
    HapticFeedback.lightImpact();
    return state.copyWith(isInverseModeEnabled: !state.isInverseModeEnabled);
  }

  static CalculatorState toggleAngleMode(CalculatorState state) {
    HapticFeedback.lightImpact();
    return state.copyWith(isRadianMode: !state.isRadianMode);
  }

  // Memory functions with haptic feedback
  static CalculatorState memoryStore(CalculatorState state) {
    HapticFeedback.mediumImpact();
    double value = double.tryParse(state.display) ?? 0;
    List<double> newMemory = List.from(state.memory);
    if (newMemory.length >= 10) {
      newMemory.removeAt(0);
    }
    newMemory.add(value);
    return state.copyWith(memory: newMemory);
  }

  static CalculatorState memoryRecall(CalculatorState state) {
    HapticFeedback.lightImpact();
    if (state.memory.isEmpty) return state;
    double value = state.memory.last;
    return state.copyWith(
      display: _formatResult(value),
      waitingForOperand: true,
    );
  }

  static CalculatorState memoryClear(CalculatorState state) {
    HapticFeedback.mediumImpact();
    return state.copyWith(memory: []);
  }

  static CalculatorState memoryAdd(CalculatorState state) {
    HapticFeedback.lightImpact();
    if (state.memory.isEmpty) return memoryStore(state);
    double currentValue = double.tryParse(state.display) ?? 0;
    List<double> newMemory = List.from(state.memory);
    newMemory[newMemory.length - 1] += currentValue;
    return state.copyWith(memory: newMemory);
  }

  // Helper functions (same as before)
  static double _toRadians(double degrees, bool isRadianMode) {
    return isRadianMode ? degrees : degrees * math.pi / 180;
  }

  static double _toDegrees(double radians, bool isRadianMode) {
    return isRadianMode ? radians : radians * 180 / math.pi;
  }

  static int _factorial(int n) {
    if (n <= 1) return 1;
    return n * _factorial(n - 1);
  }

  static CalculatorState _performCalculation(CalculatorState state) {
    double inputValue = double.tryParse(state.display) ?? 0;
    double result;

    try {
      switch (state.operator) {
        case '+':
          result = state.firstOperand! + inputValue;
          break;
        case '-':
          result = state.firstOperand! - inputValue;
          break;
        case '×':
          result = state.firstOperand! * inputValue;
          break;
        case '÷':
          if (inputValue == 0) throw Exception('Division by zero');
          result = state.firstOperand! / inputValue;
          break;
        case '^':
          result = math.pow(state.firstOperand!, inputValue).toDouble();
          break;
        case 'mod':
          result = state.firstOperand! % inputValue;
          break;
        default:
          return state;
      }

      String displayResult = _formatResult(result);
      
      return state.copyWith(
        display: displayResult,
        firstOperand: result,
        waitingForOperand: true,
        clearOperator: true,
      );
    } catch (e) {
      return state.copyWith(
        display: 'Error',
        hasError: true,
      );
    }
  }

  static String _formatResult(double result) {
    if (result.isInfinite) return '∞';
    if (result.isNaN) return 'Error';
    
    if (result.abs() > 1e9 || (result.abs() < 1e-6 && result != 0)) {
      return result.toStringAsExponential(6);
    }
    
    if (result == result.toInt()) {
      return result.toInt().toString();
    }
    
    String formatted = result.toStringAsFixed(10);
    formatted = formatted.replaceAll(RegExp(r'0*$'), '');
    formatted = formatted.replaceAll(RegExp(r'\.$'), '');
    
    if (formatted.length > maxDigits) {
      return result.toStringAsExponential(6);
    }
    
    return formatted;
  }

  static CalculatorState _resetState(CalculatorState state) {
    return CalculatorState(
      isRadianMode: state.isRadianMode,
      memory: state.memory,
      history: state.history,
    );
  }
}

// UI Components
class CalculatorScreen extends StatefulWidget {
  @override
  _CalculatorScreenState createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> with TickerProviderStateMixin {
  CalculatorState _state = const CalculatorState();
  late AnimationController _displayAnimationController;
  late Animation<double> _displayAnimation;
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    _displayAnimationController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );
    _displayAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _displayAnimationController,
      curve: Curves.easeOutCubic,
    ));

    // Start history server
    HistoryService.startServer();
  }

  @override
  void dispose() {
    _displayAnimationController.dispose();
    HistoryService.stopServer();
    super.dispose();
  }

  void _handleInput(String input) async {
    HapticFeedback.selectionClick();
    _displayAnimationController.forward().then((_) {
      _displayAnimationController.reverse();
    });

    setState(() async {
      if (RegExp(r'^[0-9]$').hasMatch(input)) {
        _state = CalculatorLogic.inputDigit(_state, input);
      } else {
        switch (input) {
          case '.':
            _state = CalculatorLogic.inputDecimal(_state);
            break;
          case '+':
          case '-':
          case '×':
          case '÷':
          case '^':
          case 'mod':
            _state = CalculatorLogic.inputOperator(_state, input);
            break;
          case '=':
            _state = await CalculatorLogic.calculate(_state);
            break;
          case 'C':
            _state = CalculatorLogic.clear(_state);
            break;
          case 'AC':
            _state = CalculatorLogic.allClear(_state);
            break;
          case 'INV':
            _state = CalculatorLogic.toggleInverse(_state);
            break;
          case 'RAD':
          case 'DEG':
            _state = CalculatorLogic.toggleAngleMode(_state);
            break;
          case 'MS':
            _state = CalculatorLogic.memoryStore(_state);
            break;
          case 'MR':
            _state = CalculatorLogic.memoryRecall(_state);
            break;
          case 'MC':
            _state = CalculatorLogic.memoryClear(_state);
            break;
          case 'M+':
            _state = CalculatorLogic.memoryAdd(_state);
            break;
          default:
            _state = await CalculatorLogic.performFunction(_state, input);
            break;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? Color(0xFF1C1C1E) : Color(0xFFF2F2F7),
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _showHistory = !_showHistory;
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? Color(0xFF2C2C2E) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history,
                            size: 18,
                            color: Theme.of(context).primaryColor,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'History',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      if (_state.memory.isNotEmpty)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Color(0xFF007AFF),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'M',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      if (_state.memory.isNotEmpty) SizedBox(width: 12),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _state.isRadianMode ? Color(0xFF34C759) : Color(0xFFFF9500),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          _state.isRadianMode ? 'RAD' : 'DEG',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (_state.isInverseModeEnabled) ...[
                        SizedBox(width: 12),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Color(0xFFAF52DE),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'INV',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            
            // Display
            AppleStyleDisplay(
              display: _state.display,
              expression: _state.expression,
              animation: _displayAnimation,
            ),
            
            // History panel
            if (_showHistory)
              HistoryPanel(
                history: _state.history,
                onClose: () => setState(() => _showHistory = false),
                onClear: () => _handleInput('AC'),
              ),
            
            // Button grid
            Expanded(
              child: AppleStyleButtonGrid(
                onInput: _handleInput,
                state: _state,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppleStyleDisplay extends StatelessWidget {
  final String display;
  final String expression;
  final Animation<double> animation;

  const AppleStyleDisplay({
    Key? key,
    required this.display,
    required this.expression,
    required this.animation,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? Color(0xFF2C2C2E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (expression.isNotEmpty)
            Text(
              expression,
              style: TextStyle(
                fontSize: 18,
                color: isDark ? Colors.white70 : Colors.black54,
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.right,
            ),
          SizedBox(height: 8),
          AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (animation.value * 0.02),
                child: Text(
                  display,
                  style: TextStyle(
                    fontSize: 48,
                    color: isDark ? Colors.white : Colors.black,
                    fontWeight: FontWeight.w200,
                    letterSpacing: -1,
                  ),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class HistoryPanel extends StatelessWidget {
  final List<CalculationHistory> history;
  final VoidCallback onClose;
  final VoidCallback onClear;

  const HistoryPanel({
    Key? key,
    required this.history,
    required this.onClose,
    required this.onClear,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      height: 200,
      margin: EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? Color(0xFF2C2C2E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'History',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: onClear,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Color(0xFFFF3B30),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Clear',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    GestureDetector(
                      onTap: onClose,
                      child: Icon(
                        Icons.close,
                        color: isDark ? Colors.white70 : Colors.black54,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: isDark ? Colors.white12 : Colors.black12),
          // History list
          Expanded(
            child: history.isEmpty
                ? Center(
                    child: Text(
                      'No calculations yet',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontSize: 16,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    itemCount: history.length,
                    reverse: true,
                    itemBuilder: (context, index) {
                      final item = history[history.length - 1 - index];
                      return Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.expression,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark ? Colors.white70 : Colors.black54,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 16),
                            Text(
                              item.result,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class AppleStyleButtonGrid extends StatelessWidget {
  final Function(String) onInput;
  final CalculatorState state;

  const AppleStyleButtonGrid({
    Key? key,
    required this.onInput,
    required this.state,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          _buildButtonRow(['AC', 'C', '(', ')', 'mod']),
          _buildButtonRow(['INV', 'sin', 'ln', '!', '÷']),
          _buildButtonRow(['π', 'cos', 'log', '^', '×']),
          _buildButtonRow(['e', 'tan', '√', '∛', '-']),
          _buildButtonRow(['MS', 'MR', 'MC', 'M+', '+']),
          _buildButtonRow(['x²', '7', '8', '9', '+/-']),
          _buildButtonRow(['x³', '4', '5', '6', '%']),
          _buildButtonRow(['1/x', '1', '2', '3', '=']),
          _buildButtonRow([state.isRadianMode ? 'RAD' : 'DEG', '0', '.', '=', '']),
        ],
      ),
    );
  }

  Widget _buildButtonRow(List<String> buttons) {
    return Expanded(
      child: Row(
        children: buttons.asMap().entries.map((entry) {
          final button = entry.value;
          if (button.isEmpty) {
            return Expanded(child: Container());
          }
          return Expanded(
            flex: button == '=' && entry.key == 3 ? 2 : 1,
            child: Padding(
              padding: EdgeInsets.all(4),
              child: AppleStyleButton(
                text: button,
                onPressed: () => onInput(button),
                isInverse: state.isInverseModeEnabled && 
                          ['sin', 'cos', 'tan', 'ln', 'log', 'x²', '√', '∛'].contains(button),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class AppleStyleButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isInverse;

  const AppleStyleButton({
    Key? key,
    required this.text,
    required this.onPressed,
    this.isInverse = false,
  }) : super(key: key);

  @override
  _AppleStyleButtonState createState() => _AppleStyleButtonState();
}

class _AppleStyleButtonState extends State<AppleStyleButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTapDown: (_) => _animationController.forward(),
      onTapUp: (_) => _animationController.reverse(),
      onTapCancel: () => _animationController.reverse(),
      onTap: widget.onPressed,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              height: 60,
              decoration: BoxDecoration(
                color: _getButtonColor(isDark),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _getDisplayText(),
                  style: TextStyle(
                    fontSize: _getFontSize(),
                    fontWeight: FontWeight.w500,
                    color: _getTextColor(isDark),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _getDisplayText() {
    if (widget.isInverse) {
      switch (widget.text) {
        case 'sin': return 'asin';
        case 'cos': return 'acos';
        case 'tan': return 'atan';
        case 'ln': return 'eˣ';
        case 'log': return '10ˣ';
        case 'x²': return '√x';
        case '√': return 'x²';
        case '∛': return 'x³';
        default: return widget.text;
      }
    }
    return widget.text;
  }

  double _getFontSize() {
    if (widget.text.length > 3) return 14;
    if (widget.text.length > 2) return 16;
    return 20;
  }

  Color _getButtonColor(bool isDark) {
    // Clear buttons
    if (['AC', 'C'].contains(widget.text)) {
      return Color(0xFFFF3B30);
    }
    // Basic operators
    else if (['+', '-', '×', '÷', '=', '^', 'mod'].contains(widget.text)) {
      return Color(0xFFFF9500);
    }
    // Scientific functions
    else if (['sin', 'cos', 'tan', 'ln', 'log', '√', '∛', 'x²', 'x³', '1/x', '!', '%', '+/-'].contains(widget.text)) {
      return widget.isInverse ? Color(0xFFAF52DE) : Color(0xFF007AFF);
    }
    // Constants and modes
    else if (['π', 'e', 'INV', 'RAD', 'DEG'].contains(widget.text)) {
      return Color(0xFF34C759);
    }
    // Memory functions
    else if (['MS', 'MR', 'MC', 'M+'].contains(widget.text)) {
      return Color(0xFF5856D6);
    }
    // Parentheses
    else if (['(', ')'].contains(widget.text)) {
      return Color(0xFF32ADE6);
    }
    // Numbers and decimal point
    else {
      return isDark ? Color(0xFF3A3A3C) : Color(0xFFF2F2F7);
    }
  }

  Color _getTextColor(bool isDark) {
    // White text for colored buttons
    if (!['.', '0', '1', '2', '3', '4', '5', '6', '7', '8', '9'].contains(widget.text)) {
      return Colors.white;
    }
    // Theme-based text for number buttons
    else {
      return isDark ? Colors.white : Colors.black;
    }
  }
    }