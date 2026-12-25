import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import '../service/api_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_snackbar.dart';

class Register extends StatefulWidget {
  const Register({super.key});

  @override
  State<Register> createState() => _RegisterState();
}

class _RegisterState extends State<Register> {
  final formkey = GlobalKey<FormState>();

  String? gender = 'male';
  bool busy = false;

  bool hidePassword = true;
  bool hideConfirmPassword = true;

  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final dateOfBirthController = TextEditingController();
  final cityController = TextEditingController();

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    dateOfBirthController.dispose();
    cityController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !formkey.currentState!.validate()) return;

    setState(() => busy = true);

    try {
      final response = await ApiService.register(
        username: usernameController.text,
        email: emailController.text,
        password: passwordController.text,
        dateOfBirth: dateOfBirthController.text,
        gender: gender!,
        phoneNumber: phoneController.text,
        city: cityController.text,
      );

      if (!mounted) return;

      setState(() => busy = false);

      final ok = response['status'] == true;

      showMessage(
        context,
        ok
            ? 'Registration successful!'
            : '${response['message'] ?? 'Registration failed'}',
        success: ok,
      );

      if (ok) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() => busy = false);

      showMessage(context, 'Unable to connect. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formkey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppLogo(),
                    const SizedBox(height: 12),

                    Text(
                      'Woogly',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),

                    const Text(
                      'User management portal',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 28),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Create an account',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),

                            const SizedBox(height: 20),

                            // Username
                            TextFormField(
                              controller: usernameController,
                              decoration: const InputDecoration(
                                labelText: 'Username',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Please enter a username';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            // Email
                            TextFormField(
                              controller: emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Please enter an email';
                                }
                                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+')
                                    .hasMatch(v)) {
                                  return 'Please enter a valid email';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            // Phone
                            TextFormField(
                              controller: phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone Number',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Please enter a phone number';
                                }
                                if (!RegExp(r'^\d{10}$').hasMatch(v)) {
                                  return 'Please enter a valid 10-digit phone number';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            // Gender
                            Text(
                              'Gender',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),

                            const SizedBox(height: 8),

                            Wrap(
                              spacing: 12,
                              children: [
                                for (final g in ['male', 'female', 'other'])
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Radio<String>(
                                        value: g,
                                        groupValue: gender,
                                        onChanged: (value) {
                                          setState(() => gender = value);
                                        },
                                      ),
                                      Text(g[0].toUpperCase() + g.substring(1)),
                                    ],
                                  ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Date of Birth
                            TextFormField(
                              controller: dateOfBirthController,
                              readOnly: true,
                              onTap: () async {
                                final pickedDate = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime(1900),
                                  lastDate: DateTime.now(),
                                );

                                if (pickedDate != null) {
                                  dateOfBirthController.text =
                                      "${pickedDate.day.toString().padLeft(2, '0')}-"
                                      "${pickedDate.month.toString().padLeft(2, '0')}-"
                                      "${pickedDate.year}";
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'Date Of Birth',
                                hintText: 'DD-MM-YYYY',
                                prefixIcon: Icon(Icons.calendar_today_outlined),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Please enter your date of birth';
                                }
                                if (!RegExp(r'^\d{2}-\d{2}-\d{4}$')
                                    .hasMatch(v)) {
                                  return 'Please enter a valid date in DD-MM-YYYY format';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            // City
                            TextFormField(
                              controller: cityController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'City',
                                prefixIcon: Icon(Icons.location_city_outlined),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Please enter your city';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            // Password
                            TextFormField(
                              controller: passwordController,
                              obscureText: hidePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      hidePassword = !hidePassword;
                                    });
                                  },
                                  icon: Icon(
                                    hidePassword
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Please enter your password';
                                }

                                if (v.length < 8 || v.length > 20) {
                                  return 'Password must be between 8 and 20 characters long';
                                }

                                if (!RegExp(
                                  r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).+$',
                                ).hasMatch(v)) {
                                  return 'Use uppercase, lowercase, number and special character';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            // Confirm Password
                            TextFormField(
                              controller: confirmPasswordController,
                              obscureText: hideConfirmPassword,
                              decoration: InputDecoration(
                                labelText: 'Confirm Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      hideConfirmPassword =
                                          !hideConfirmPassword;
                                    });
                                  },
                                  icon: Icon(
                                    hideConfirmPassword
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Please confirm your password';
                                }

                                if (v != passwordController.text) {
                                  return 'Passwords do not match';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 20),

                            // Register Button
                            ElevatedButton(
                              onPressed: busy ? null : submit,
                              child: busy
                                  ? const SpinKitThreeBounce(
                                      color: Colors.white,
                                      size: 20,
                                    )
                                  : const Text('Register'),
                            ),

                            // Login Navigation
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => Navigator.pop(context),
                              child: const Text(
                                'Already have an account? Login',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
