import 'package:flutter/material.dart';
import 'package:quick_sign_flutter/main.dart';
import 'package:quick_sign_flutter/utils/AuthManager.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

enum UserRole { student, lecturer }

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  _LoginState createState() => _LoginState();
}

class _LoginState extends State<Login> {
  bool isRegistering = false;
  UserRole _selectedRole = UserRole.student;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      tryAutoLogin();
    });
  }

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _matricController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final primaryColor = Color(0xFF45C249);
    final backgroundColor = Color(0xFF121212);
    final cardColor = Color(0xFF1E1E2C);
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/cover_photo.png', // your image path
            fit: BoxFit.cover,
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 500),
                child: Card(
                  color: cardColor,
                  elevation: 16,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isRegistering ? 'Create Account' : 'Login',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Role selector pills
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[850],
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _rolePill(UserRole.student, 'Student', primaryColor),
                              _rolePill(UserRole.lecturer, 'Lecturer', primaryColor),
                            ],
                          ),
                        ),

                        const SizedBox(height: 32),

                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              if (isRegistering)
                                _buildTextField(
                                  controller: _usernameController,
                                  label: 'Full Name',
                                  icon: Icons.person_outline,
                                  validatorMsg: 'Enter full name',
                                ),

                              _buildTextField(
                                controller: _matricController,
                                label: _selectedRole == UserRole.student
                                    ? 'Matric Number'
                                    : 'Lecturer ID',
                                icon: Icons.badge_outlined,
                                validatorMsg:
                                'Enter your ${_selectedRole == UserRole.student ? 'Matric Number' : 'Lecturer ID'}',
                              ),

                              _buildTextField(
                                controller: _passwordController,
                                label: 'Password',
                                icon: Icons.lock_outline,
                                obscureText: true,
                                validatorMsg: 'Enter password',
                              ),

                              const SizedBox(height: 30),

                              // Submit button with gradient
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    elevation: 8,
                                  ),
                                  onPressed: _handleSubmit,
                                  child: Ink(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [primaryColor, primaryColor.withValues(alpha: 0.8)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    child: Container(
                                      alignment: Alignment.center,
                                      child: Text(
                                        isRegistering ? 'Register' : 'Login',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                          letterSpacing: 1.1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    isRegistering = !isRegistering;
                                    _formKey.currentState?.reset();
                                    _matricController.clear();
                                    _usernameController.clear();
                                    _passwordController.clear();
                                  });
                                },
                                child: Text(
                                  isRegistering
                                      ? 'Already have an account? Login'
                                      : 'Don\'t have an account? Create one',
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]
      ),
    );
  }

  void tryAutoLogin() async {
    if (await QrScannerMain.dataStorer.getCredentials() != null) {
      EasyLoading.show(status: 'Attempting Auto Login',
        indicator: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(20)),
            color: Colors.white60
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/gifs/loading.gif', width: 120, height: 120),
                const SizedBox(height: 10),
                const Text("Attempting Auto Login",
                    style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        )
      );

      // Run your async login task
      Pair<bool, String> loggedIn = await AuthManager(QrScannerMain.dataStorer).tryAutoLogin();

      EasyLoading.dismiss();

      if (!loggedIn.first) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Auto login failed, please login manually.")),
        );
      } else {
        Navigator.popAndPushNamed(context,
            '/${loggedIn.second.toLowerCase() == "user" ? "student" : "admin"}_home');
      }
    }
  }

  Widget _rolePill(UserRole role, String label, Color activeColor) {
    final bool selected = _selectedRole == role;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: GestureDetector(
          onTap: () {
            setState(() {
              _selectedRole = role;
            });
          },
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.grey[400],
                fontWeight: FontWeight.bold,
                fontSize: 16,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String validatorMsg,
    IconData? icon,
    bool obscureText = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        style: TextStyle(color: Colors.white),
        cursorColor: Colors.white70,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey[400]),
          prefixIcon: icon != null ? Icon(icon, color: Colors.grey[400]) : null,
          filled: true,
          fillColor: Colors.grey[850],
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey[800]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.blueAccent.shade400, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.red.shade400, width: 2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.red.shade700, width: 2),
          ),
        ),
        validator: (value) => value == null || value.isEmpty ? validatorMsg : null,
      ),
    );
  }

  void _handleSubmit() {
    if (_formKey.currentState!.validate()) {
      if (isRegistering) {
        switch (_selectedRole) {
          case UserRole.student:
            QrScannerMain.manager.sendMessage({
              "command": "create_user",
              "id": _matricController.text,
              "name": _usernameController.text,
              "password": _passwordController.text,
            }, awaitResponse: true).then((resp) {
              if (resp != null && resp['command'] == "create_user_ack") {
                Navigator.popAndPushNamed(context, '/student_home');
                QrScannerMain.userCode = _matricController.text;
                QrScannerMain.dataStorer.saveCredentials(
                    _matricController.text,
                    _passwordController.text,
                  "user"
                );
              } else {
                _showSnackBar('Registration failed: ${resp['reason']}');
              }
            });
            break;
          case UserRole.lecturer:
            QrScannerMain.manager.sendMessage({
              "command": "create_admin",
              "id": _matricController.text,
              "name": _usernameController.text,
              "password": _passwordController.text,
            }, awaitResponse: true).then((resp) {
              if (resp != null && resp['command'] == "create_admin_ack") {
                _showSnackBar(resp['message'] ?? 'Registration successful', color: Colors.greenAccent.shade200);
              } else {
                _showSnackBar('Registration failed: ${resp['reason']}');
              }
            });
            break;
        }
      }
      else {
        switch (_selectedRole) {
          case UserRole.student:
            QrScannerMain.manager.sendMessage({
              "command": "login",
              "id": _matricController.text,
              "password": _passwordController.text,
              "role": "user",
            }, awaitResponse: true).then((resp) {
              if (resp != null && resp['command'] == "login_ack") {
                if (resp['status'] == "success") {
                  Navigator.popAndPushNamed(context, '/student_home');
                  QrScannerMain.userCode = _matricController.text;
                  QrScannerMain.dataStorer.saveCredentials(
                      _matricController.text,
                      _passwordController.text,
                      "user"
                  );
                } else {
                  _showSnackBar(resp['reason'] ?? 'Login failed');
                }
              } else {
                _showSnackBar('A fatal error occurred: ${resp['reason']}');
              }
            });
            break;
          case UserRole.lecturer:
            QrScannerMain.manager.sendMessage({
              "command": "login",
              "id": _matricController.text,
              "password": _passwordController.text,
              "role": "admin",
            }, awaitResponse: true).then((resp) {
              if (resp != null && resp['command'] == "login_ack") {
                if (resp['status'] == "success") {
                  Navigator.popAndPushNamed(context, '/admin_home');
                  QrScannerMain.userCode = _matricController.text;
                  QrScannerMain.dataStorer.saveCredentials(
                      _matricController.text,
                      _passwordController.text,
                      "admin"
                  );
                } else {
                  _showSnackBar(resp['reason'] ?? 'Login failed');
                }
              } else {
                _showSnackBar('A fatal error occurred: ${resp['reason']}');
              }
            });
            break;
        }
      }
    }
  }

  void _showSnackBar(String msg, { Color color = Colors.redAccent}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }
}
