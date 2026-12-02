import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:rive/rive.dart' hide LinearGradient;

import 'dart:async';

//5.1 Importar Firebase Auth y la pantalla de productos
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'products_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isObscure = true;

  StateMachineController? _controller;
  SMIBool? _isChecking;
  SMIBool? _isHandsUp;
  SMITrigger? _trigSuccess;
  SMITrigger? _trigFail;
  SMINumber? _numLook;

  Timer? _typingDebounce;

  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final _resetEmailCtrl = TextEditingController();

  //5.2 Variable para mostrar el CircularProgressIndicator mientras carga
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _isYahooLoading = false;

  void _showGlobalError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(
            'Credenciales inválidas. Verifica tu correo y contraseña.',
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  //4.4 Dar acción al botón
  //5.3 Convertir _onLogin en asíncrono (Future<void> ... async)
  Future<void> _onLogin() async {
    final email = emailCtrl.text.trim();
    final pass = passwordCtrl.text;

    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0;

    // Hito 1 - A (OWASP): Solo validar que los campos no estén vacíos (sin Regex ni errores por campo)
    if (email.isEmpty || pass.isEmpty) {
      _trigFail?.fire();
      _showGlobalError();
      return;
    }

    //5.4 Activar el CircularProgressIndicator
    setState(() {
      _isLoading = true;
    });

    try {
      //5.5 Autenticar usuario en Firebase (esperamos un par de segundos para ver el loading)
      await Future.delayed(const Duration(seconds: 2));
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: pass,
      );

      //5.6 Apagar loading, disparar éxito del osito y esperar a que termine su animación
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      //5.7 Navegar a la pantalla de productos de Spring Boot
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      //5.8 Si Firebase rechaza el login, apagar loading, mostrar osito triste y mensaje global único (OWASP)
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      _showGlobalError();
    }
  }

  // Hito 2 - C (h2-8): Inicio de sesión con Google integrado al flujo del osito
  Future<void> _onGoogleLogin() async {
    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0;

    setState(() {
      _isGoogleLoading = true;
    });

    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      } else {
        try {
          final GoogleSignIn googleSignIn = GoogleSignIn(
            serverClientId:
                '874125875022-b3v6lkiitbaqjkvojccqo4eo4fmldm5p.apps.googleusercontent.com',
          );
          await googleSignIn.signOut();
          final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

          if (googleUser == null) {
            if (!mounted) return;
            setState(() {
              _isGoogleLoading = false;
            });
            return;
          }

          final GoogleSignInAuthentication googleAuth =
              await googleUser.authentication;
          final OAuthCredential credential = GoogleAuthProvider.credential(
            accessToken: googleAuth.accessToken,
            idToken: googleAuth.idToken,
          );

          await FirebaseAuth.instance.signInWithCredential(credential);
        } catch (_) {
          // Respaldo directo con FirebaseAuth si aún no está registrada la huella SHA-1 en Firebase Console
          await FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider());
        }
      }

      if (!mounted) return;
      setState(() {
        _isGoogleLoading = false;
      });

      // El osito celebra y después de 2 segundos navega al catálogo
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      debugPrint('Error Google Sign-In: $e');
      if (!mounted) return;
      setState(() {
        _isGoogleLoading = false;
      });
      _trigFail?.fire();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'No se pudo iniciar sesión con Google. Inténtalo de nuevo.',
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  // Inicio de sesión con Yahoo (OAuthProvider('yahoo.com')) integrado al flujo del osito
  Future<void> _onYahooLogin() async {
    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0;

    setState(() {
      _isYahooLoading = true;
    });

    try {
      final yahooProvider = OAuthProvider('yahoo.com');
      yahooProvider.setCustomParameters({'prompt': 'login'});

      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(yahooProvider);
      } else {
        await FirebaseAuth.instance.signInWithProvider(yahooProvider);
      }

      if (!mounted) return;
      setState(() {
        _isYahooLoading = false;
      });

      // El osito celebra y después de 2 segundos navega al catálogo
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      debugPrint('Error Yahoo Sign-In: $e');
      if (!mounted) return;
      setState(() {
        _isYahooLoading = false;
      });
      _trigFail?.fire();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'No se pudo iniciar sesión con Yahoo. Inténtalo de nuevo.',
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  // Hito 1 - C (h1-7): Hacer funcional "Forgot password?" con Dialog y sendPasswordResetEmail
  Future<void> _showForgotPasswordDialog() async {
    _resetEmailCtrl.text = emailCtrl.text.trim();
    String? dialogError;
    bool isSending = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Recuperar contraseña'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ingresa tu correo electrónico y te enviaremos un enlace para restablecer tu contraseña.',
                      style: TextStyle(fontSize: 13.5),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _resetEmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Correo electrónico',
                        hintText: 'usuario@tecdesoftware.edu.mx',
                        errorText: dialogError,
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSending
                      ? null
                      : () {
                          FocusScope.of(dialogContext).unfocus();
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: isSending
                      ? null
                      : () async {
                          final resetEmail = _resetEmailCtrl.text.trim();
                          if (resetEmail.isEmpty || !resetEmail.contains('@')) {
                            setDialogState(() {
                              dialogError = 'Ingresa un correo válido';
                            });
                            return;
                          }

                          setDialogState(() {
                            dialogError = null;
                            isSending = true;
                          });

                          try {
                            await FirebaseAuth.instance.sendPasswordResetEmail(
                              email: resetEmail,
                            );
                            if (!dialogContext.mounted) return;
                            FocusScope.of(dialogContext).unfocus();
                            Navigator.pop(dialogContext);

                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Correo de recuperación enviado a $resetEmail. Revisa tu bandeja o spam.',
                                  ),
                                  backgroundColor: Colors.green.shade700,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                          } on FirebaseAuthException catch (e) {
                            setDialogState(() {
                              isSending = false;
                              dialogError = e.code == 'invalid-email'
                                  ? 'El formato del correo no es válido'
                                  : 'No se pudo enviar el correo. Verifica la dirección.';
                            });
                          } catch (_) {
                            setDialogState(() {
                              isSending = false;
                              dialogError =
                                  'Error al enviar el correo de recuperación';
                            });
                          }
                        },
                  child: isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Enviar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _emailFocusNode.addListener(() {
      if (_emailFocusNode.hasFocus) {
        if (_isHandsUp != null) {
          _isHandsUp?.change(false);
          _numLook?.value = 50;
        }
      }
    });

    _passwordFocusNode.addListener(() {
      _isHandsUp?.change(_passwordFocusNode.hasFocus);
    });
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
          child: Column(
            children: [
              // Espacio superior reservado para personaje ilustrado interactivo (osito 2D)
              Container(
                width: 175,
                height: 175,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                clipBehavior: Clip.antiAlias,
                child: RiveAnimation.asset(
                  'assets/login-bear-animation.riv',
                  stateMachines: ['Login Machine'],
                  onInit: (artboard) {
                    _controller = StateMachineController.fromArtboard(
                      artboard,
                      'Login Machine',
                    );
                    if (_controller == null) return;
                    artboard.addController(_controller!);
                    _isChecking = _controller?.findSMI('isChecking');
                    _isHandsUp = _controller?.findSMI('isHandsUp');
                    _trigSuccess = _controller?.findSMI('trigSuccess');
                    _trigFail = _controller?.findSMI('trigFail');
                    _numLook = _controller?.findSMI('numLook');
                  },
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Bienvenido a tu bodega',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.25,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Control de almacén e inventario',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 18),
              // Tarjeta blanca limpia con borde sutil #E2E8F0
              Container(
                width: size.width,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Iniciar sesión',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ingresa con tus credenciales de personal autorizado.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: emailCtrl,
                      focusNode: _emailFocusNode,
                      onChanged: (value) {
                        if (_isChecking != null) {
                          _isChecking!.change(true);
                          final look = (value.length / 70.0 * 100).clamp(
                            0.0,
                            100.0,
                          );
                          _numLook?.value = look;
                          _typingDebounce?.cancel();
                          _typingDebounce = Timer(
                            const Duration(seconds: 3),
                            () {
                              if (!mounted) return;
                              _isChecking?.change(false);
                            },
                          );
                        }
                      },
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        hintText: 'usuario@tecdesoftware.edu.mx',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: passwordCtrl,
                      focusNode: _passwordFocusNode,
                      onChanged: (value) {
                        if (_isHandsUp != null) {
                          _isHandsUp!.change(true);
                        }
                      },
                      obscureText: _isObscure,
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        hintText: 'Ingresa tu contraseña',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isObscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: const Color(0xFF64748B),
                          ),
                          onPressed: () {
                            setState(() {
                              _isObscure = !_isObscure;
                            });
                          },
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _showForgotPasswordDialog,
                        child: const Text(
                          '¿Olvidaste tu contraseña?',
                          style: TextStyle(
                            color: Color(0xFF0F766E),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Botón sólido verde petróleo (#0F766E)
                    SizedBox(
                      width: size.width,
                      height: 48,
                      child: ElevatedButton(
                        onPressed:
                            (_isLoading || _isGoogleLoading || _isYahooLoading)
                            ? null
                            : _onLogin,
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.2,
                                ),
                              )
                            : const Text('Iniciar sesión'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Botón secundario blanco con borde sutil "Continuar con Google"
                    SizedBox(
                      width: size.width,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed:
                            (_isLoading || _isGoogleLoading || _isYahooLoading)
                            ? null
                            : _onGoogleLogin,
                        icon: _isGoogleLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF0F766E),
                                ),
                              )
                            : const Icon(
                                Icons.g_mobiledata_rounded,
                                size: 28,
                                color: Color(0xFF0F766E),
                              ),
                        label: const Text('Continuar con Google'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Botón secundario "Continuar con Yahoo"
                    SizedBox(
                      width: size.width,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed:
                            (_isLoading || _isGoogleLoading || _isYahooLoading)
                            ? null
                            : _onYahooLogin,
                        icon: _isYahooLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF6001D2),
                                ),
                              )
                            : const Text(
                                'Y!',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF6001D2),
                                ),
                              ),
                        label: const Text('Continuar con Yahoo'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '¿No tienes una cuenta?',
                    style: TextStyle(color: Color(0xFF64748B)),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SignUpScreen()),
                      );
                    },
                    child: const Text(
                      'Regístrate',
                      style: TextStyle(
                        color: Color(0xFF0F766E),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    emailCtrl.dispose();
    passwordCtrl.dispose();
    _resetEmailCtrl.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _typingDebounce?.cancel();
    super.dispose();
  }
}