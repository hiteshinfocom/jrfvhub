
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/notification_service.dart';
import '../../config/routes.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController userController =
      TextEditingController();

  final TextEditingController passController =
      TextEditingController();

  final FocusNode userFocus = FocusNode();
  final FocusNode passFocus = FocusNode();

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  bool loading = false;
  bool hidePassword = true;

  static const Color navy = Color(0xff101C3D);
  static const Color primary = Color(0xff4F46E5);
  static const Color background = Color(0xffF4F6FC);

  @override
  void dispose() {
    userController.dispose();
    passController.dispose();
    userFocus.dispose();
    passFocus.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() => loading = true);

    try {
      final response = await AuthService.login(
        vendorCode: userController.text.trim(),
        password: passController.text.trim(),
      );

      if (!mounted) return;

      if (response != null && response["success"] == true) {
        await NotificationService.instance.syncToken();

        if (!mounted) return;

        Get.snackbar(
          "Login Successful",
          response["message"] ?? "Welcome to JRF V-HUB",
          backgroundColor: const Color(0xff15803D),
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );

        Get.offAllNamed(Routes.dashboard);
      } else {
        Get.snackbar(
          "Login Failed",
          response?["message"] ?? "Invalid Credentials",
          backgroundColor: const Color(0xffDC2626),
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
      }
    } catch (e) {
      if (!mounted) return;

      Get.snackbar(
        "Connection Error",
        e.toString(),
        backgroundColor: const Color(0xffDC2626),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Widget buildInput({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool password = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: navy,
          ),
        ),
        const SizedBox(height: 9),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          obscureText: password && hidePassword,
          textInputAction:
              password ? TextInputAction.done : TextInputAction.next,
          onFieldSubmitted: (_) {
            if (password) {
              login();
            } else {
              FocusScope.of(context).requestFocus(passFocus);
            }
          },
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return password
                  ? "Please enter your password"
                  : "Please enter your Vendor ID";
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Color(0xffA0A8B9),
              fontSize: 14,
            ),
            prefixIcon: Icon(
              icon,
              color: primary,
              size: 21,
            ),
            suffixIcon: password
                ? IconButton(
                    onPressed: () {
                      setState(() {
                        hidePassword = !hidePassword;
                      });
                    },
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.grey,
                    ),
                  )
                : null,
            filled: true,
            fillColor: const Color(0xffF7F8FC),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: Color(0xffE7EAF2),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: Color(0xffE7EAF2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: primary,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: Colors.red,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 650;

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          // TOP BACKGROUND
          Container(
            height: size.height * 0.40,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xff101C3D),
                  Color(0xff283D78),
                  Color(0xff4F46E5),
                ],
              ),
            ),
          ),

          // DECORATIVE CIRCLES
          Positioned(
            top: -85,
            right: -65,
            child: _circle(220, Colors.white.withOpacity(0.045)),
          ),
          Positioned(
            top: 120,
            left: -85,
            child: _circle(180, Colors.white.withOpacity(0.045)),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 35),

                        // BRANDING
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 25,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            "assets/images/logo1.png",
                            width: 75,
                            height: 75,
                            fit: BoxFit.contain,
                          ),
                        ),

                        const SizedBox(height: 17),

                        const Text(
                          "JRF V-HUB",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),

                        const SizedBox(height: 7),

                        const Text(
                          "VENDOR MANAGEMENT PORTAL",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2,
                          ),
                        ),

                        const SizedBox(height: 30),

                        // LOGIN CARD
                        Center(
                          child: Container(
                            width: isWide ? 440 : double.infinity,
                            margin: const EdgeInsets.symmetric(
                              horizontal: 22,
                            ),
                            padding: const EdgeInsets.all(26),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: navy.withOpacity(0.10),
                                  blurRadius: 30,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: Form(
                              key: formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Welcome Back!",
                                    style: TextStyle(
                                      fontSize: 25,
                                      fontWeight: FontWeight.w800,
                                      color: navy,
                                    ),
                                  ),

                                  const SizedBox(height: 7),

                                  const Text(
                                    "Sign in to access your vendor account.",
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xff8490A5),
                                    ),
                                  ),

                                  const SizedBox(height: 30),

                                  buildInput(
                                    label: "Vendor ID",
                                    hint: "Enter your Vendor ID",
                                    icon: Icons.person_outline_rounded,
                                    controller: userController,
                                    focusNode: userFocus,
                                  ),

                                  const SizedBox(height: 22),

                                  buildInput(
                                    label: "Password",
                                    hint: "Enter your password",
                                    icon: Icons.lock_outline_rounded,
                                    controller: passController,
                                    focusNode: passFocus,
                                    password: true,
                                  ),

                                  const SizedBox(height: 30),

                                  // LOGIN BUTTON
                                  SizedBox(
                                    width: double.infinity,
                                    height: 55,
                                    child: ElevatedButton(
                                      onPressed: loading ? null : login,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: primary,
                                        disabledBackgroundColor:
                                            primary.withOpacity(0.65),
                                        elevation: 4,
                                        shadowColor:
                                            primary.withOpacity(0.3),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(13),
                                        ),
                                      ),
                                      child: loading
                                          ? const SizedBox(
                                              width: 23,
                                              height: 23,
                                              child:
                                                  CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2.5,
                                              ),
                                            )
                                          : const Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  "SIGN IN",
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 15,
                                                    fontWeight:
                                                        FontWeight.w800,
                                                    letterSpacing: 1,
                                                  ),
                                                ),
                                                SizedBox(width: 10),
                                                Icon(
                                                  Icons.arrow_forward_rounded,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),

                                  const SizedBox(height: 22),

                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.verified_user_outlined,
                                        color: Color(0xff16A36A),
                                        size: 16,
                                      ),
                                      SizedBox(width: 7),
                                      Text(
                                        "Secure Vendor Login",
                                        style: TextStyle(
                                          color: Color(0xff8490A5),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 35),

                        // FOOTER
                        const Text(
                          "POWERED BY",
                          style: TextStyle(
                            color: Color(0xff929BAF),
                            fontSize: 10,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 7),

                        const Text(
                          "Jupiter Roll Forming Pvt. Ltd.",
                          style: TextStyle(
                            color: navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          "© 2026 All Rights Reserved",
                          style: TextStyle(
                            color: Color(0xffA0A8B9),
                            fontSize: 11,
                          ),
                        ),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}
