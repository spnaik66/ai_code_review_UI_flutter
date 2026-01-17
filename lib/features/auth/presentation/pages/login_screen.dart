import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();
  final _githubUsernameController = TextEditingController();
  bool _isRegistering = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    _githubUsernameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _errorMessage = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final codename = _usernameController.text.trim();
    final githubUsername = _githubUsernameController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = "CREDENTIALS REQUIRED";
      });
      return;
    }

    if (_isRegistering && codename.isEmpty) {
      setState(() {
        _errorMessage = "CODENAME REQUIRED";
      });
      return;
    }

    if (_isRegistering && githubUsername.isEmpty) {
      setState(() {
        _errorMessage = "GITHUB USERNAME REQUIRED";
      });
      return;
    }

    try {
      if (_isRegistering) {
        await AuthService().register(email, password, codename, githubUsername);
      } else {
        await AuthService().signIn(email, password);
      }
    } catch (e) {
      setState(() {
        _errorMessage = "ACCESS DENIED: ${e.toString().split(']').last.trim()}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Cyberpunk Grid Background
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      body: Stack(
        children: [
          // Background Image / Texture
          Positioned.fill(
             child: Opacity(
               opacity: 0.2,
               child: Image.network(
                  "https://b.thumbs.redditmedia.com/F8jO5aJmCq6YFk1b.png", // Dark tech texture
                  fit: BoxFit.cover,
               ),
             ),
          ),

          // Center Content
          Center(
            child: SingleChildScrollView(
              child: GlassmorphicContainer(
                width: 400,
                height: _isRegistering ? 750 : 600, // Increased height for GitHub username field
                borderRadius: 1.0,
                blur: 20,
                alignment: Alignment.center,
                border: 1,
                linearGradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.cardBackground.withValues(alpha: 0.8),
                    AppTheme.cardBackground.withValues(alpha: 0.5),
                  ],
                ),
                borderGradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.neonGreen.withValues(alpha: 0.6),
                    AppTheme.neonGreen.withValues(alpha: 0.1),
                  ],
                ),
                child: SingleChildScrollView( // Added ScrollView for robustness
                  child: Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Title / Logo
                      Text(
                        "MOJO HEAD",
                        style: AppTheme.darkTheme.textTheme.displayLarge,
                      ),
                       Text(
                        "DASHBOARD 2077",
                        style: AppTheme.darkTheme.textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          letterSpacing: 4.0,
                          fontSize: 18
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Instructions
                      Text(
                        _isRegistering ? "NEW IDENTITY REGISTRATION" : "AUTHENTICATION REQUIRED",
                        style: GoogleFonts.rajdhani(
                          color: AppTheme.cyberPink,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Error Message
                      if (_errorMessage != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppTheme.cyberPink),
                            color: AppTheme.cyberPink.withValues(alpha: 0.1),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: GoogleFonts.rajdhani(color: AppTheme.cyberPink),
                            textAlign: TextAlign.center,
                          ),
                        ),

                      // Form Fields
                      if (_isRegistering)
                        _buildTextField("CODENAME", _usernameController, false),
                      if (_isRegistering) const SizedBox(height: 15),
                      if (_isRegistering)
                        _buildTextField("GITHUB USERNAME", _githubUsernameController, false),
                      if (_isRegistering) const SizedBox(height: 15),

                      _buildTextField("NEURAL LINK (EMAIL)", _emailController, false),
                      const SizedBox(height: 15),
                      _buildTextField("PASSPHRASE", _passwordController, true),
                      const SizedBox(height: 40),

                      // Main Action Button
                      _buildHoverButton(
                        text: _isRegistering ? "INITIALIZE UPLINK" : "CONNECT",
                        color: AppTheme.neonGreen,
                        onPressed: _submit,
                      ),

                      const SizedBox(height: 20),

                      // Toggle Button
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isRegistering = !_isRegistering;
                            _errorMessage = null;
                            // Clear form fields when toggling
                            if (!_isRegistering) {
                              _usernameController.clear();
                              _githubUsernameController.clear();
                            }
                          });
                        },
                        child: Text(
                          _isRegistering ? "ALREADY CONNECTED? LOGIN" : "NO ID? REGISTER",
                          style: GoogleFonts.orbitron(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ), // Close GlassmorphicContainer
          ), // Close SingleChildScrollView (Outer)
          ), // Close Center
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, bool obscure) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.orbitron(
            color: AppTheme.neonGreen,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: GoogleFonts.rajdhani(color: Colors.white),
          cursorColor: AppTheme.neonGreen,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
      ],
    );
  }

  Widget _buildHoverButton({required String text, required Color color, required VoidCallback onPressed}) {
    return HoverButton(
      onPressed: onPressed,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: Colors.transparent,
          border: Border.all(color: color, width: 2),
          boxShadow: [
             BoxShadow(
               color: color.withValues(alpha: 0.4),
               blurRadius: 10,
               spreadRadius: 1,
             )
          ]
        ),
        child: Center(
          child: Text(
            text,
            style: GoogleFonts.orbitron(
              color: color,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

// Simple Hover Effect Widget
class HoverButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;

  const HoverButton({super.key, required this.child, required this.onPressed});

  @override
  State<HoverButton> createState() => _HoverButtonState();
}

class _HoverButtonState extends State<HoverButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          transform: _isHovering ? Matrix4.diagonal3Values(1.05, 1.05, 1.05) : Matrix4.identity(),
          child: widget.child,
        ),
      ),
    );
  }
}
