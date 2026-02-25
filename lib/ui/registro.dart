import 'package:barber_shop/ui/screens/cliente.dart';
import 'package:flutter/material.dart';
import 'package:barber_shop/ui/auth/auth.dart';

class Registro extends StatefulWidget {
  const Registro({super.key});
  static String id = 'Registro';

  @override
  State<Registro> createState() => _RegistroState();
}

class _RegistroState extends State<Registro> {
  String tipoCedula = 'V';
  String codigoTelefono = '0412';
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _cedulaController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),

      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(30.0),
          child: Container(
            padding: EdgeInsets.all(10.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Hero(
                  tag: 'logo_cj',
                  child: Image(
                    image: AssetImage('assets/logo_cj.png'),
                    height: 100,
                  ),
                ),

                const SizedBox(height: 30),

                Text(
                  'REGÍSTRATE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 20),
                //nombre
                SizedBox(
                  width: size.width * 0.8,
                  child: TextFormField(
                    controller: _nombreController,
                    validator: (value) => AuthService.valNombre(value),
                    keyboardType: TextInputType.name,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.person, color: Colors.grey[700]),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey[700]!,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: const Color.fromARGB(255, 247, 142, 4),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.grey[900],
                      labelText: 'Nombre completo',
                      labelStyle: TextStyle(
                        color: Color.fromARGB(255, 61, 61, 61),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onChanged: (value) => (),
                  ),
                ),
                const SizedBox(height: 20),

                //TELEFONO
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // COMBOBOX para el código de operadora
                    SizedBox(
                      width:
                          100, // Un poco más ancho que el de cédula para que quepan los 4 dígitos
                      child: DropdownButtonFormField<String>(
                        value: codigoTelefono,
                        dropdownColor: Colors.grey[900],
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.grey[900],
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: Colors.grey[700]!,
                              width: 2,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(255, 247, 142, 4),
                              width: 2,
                            ),
                          ),
                        ),
                        items: ['0412', '0414', '0424', '0416', '0426'].map((
                          String value,
                        ) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            codigoTelefono = newValue!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),

                    // TEXTFORMFIELD para el resto del número
                    Expanded(
                      child: TextFormField(
                        controller: _telefonoController,
                        keyboardType: TextInputType.phone,
                        maxLength:
                            7, // El resto del número suelen ser 7 dígitos
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          counterText: "", // Oculta el contador de caracteres
                          prefixIcon: Icon(
                            Icons.phone_android,
                            color: Colors.grey[700],
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: Colors.grey[700]!,
                              width: 2,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(255, 247, 142, 4),
                              width: 2,
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.grey[900],
                          labelText: 'Teléfono',
                          labelStyle: const TextStyle(
                            color: Color.fromARGB(255, 61, 61, 61),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        validator: (value) => AuthService.valnumero(value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start, // Alinea el error si aparece
                  children: [
                    // COMBOBOX (Dropdown) para el tipo de cédula
                    SizedBox(
                      width: 80, // Ancho pequeño para el selector
                      child: DropdownButtonFormField<String>(
                        value: tipoCedula,
                        dropdownColor: Colors.grey[900],
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.grey[900],
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: Colors.grey[700]!,
                              width: 2,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(255, 247, 142, 4),
                              width: 2,
                            ),
                          ),
                        ),
                        items: ['V', 'E'].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            tipoCedula = newValue!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(
                      width: 10,
                    ), // Espacio entre el combo y el texto
                    // TU TEXTFORMFIELD DE CÉDULA (Expandido para ocupar el resto)
                    Expanded(
                      child: TextFormField(
                        controller: _cedulaController,
                        validator: (value) => AuthService.valCedula(value),
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          prefixIcon: Icon(
                            Icons.badge_outlined,
                            color: Colors.grey[700],
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: Colors.grey[700]!,
                              width: 2,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(255, 247, 142, 4),
                              width: 2,
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.grey[900],
                          labelText: 'Cédula de identidad',
                          labelStyle: const TextStyle(
                            color: Color.fromARGB(255, 61, 61, 61),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20), // Espaciado entre campos
                //email
                SizedBox(
                  width: size.width * 0.8,
                  child: TextFormField(
                    validator: (value) => AuthService.valCorreo(value),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.email, color: Colors.grey[700]),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey[700]!,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: const Color.fromARGB(255, 247, 142, 4),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.grey[900],
                      hintText: 'ejemplo@correo.com',
                      labelText: 'Correo electrónico',
                      labelStyle: TextStyle(
                        color: Color.fromARGB(255, 61, 61, 61),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onChanged: (value) => (),
                  ),
                ),
                const SizedBox(height: 20),
                //password
                SizedBox(
                  width: size.width * 0.8,
                  child: TextFormField(
                    validator: (value) => AuthService.validarPassword(value),
                    controller: _passController,
                    keyboardType: TextInputType.text,
                    obscureText: true,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.lock, color: Colors.grey[700]),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey[700]!,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: const Color.fromARGB(255, 247, 142, 4),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.grey[900],
                      labelText: 'Contraseña',
                      labelStyle: TextStyle(
                        color: Color.fromARGB(255, 61, 61, 61),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onChanged: (value) => (),
                  ),
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: size.width * 0.8,
                  child: TextFormField(
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'Repite la contraseña';
                      if (value != _passController.text)
                        return 'Las contraseñas no coinciden';
                      return null;
                    },
                    keyboardType: TextInputType.text,
                    obscureText: true,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: Icon(
                        Icons.lock_reset,
                        color: Colors.grey[700],
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey[700]!,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: const Color.fromARGB(255, 247, 142, 4),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.grey[900],
                      labelText: 'Confirmar Contraseña',
                      labelStyle: TextStyle(
                        color: Color.fromARGB(255, 61, 61, 61),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onChanged: (value) => (),
                  ),
                ),

                //login button
                SizedBox(height: 20),
                SizedBox(
                  width: size.width * 0.8,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 247, 142, 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () async {
                      if (_formKey.currentState!.validate()) {
                        final authService = AuthService();

                        // 1. Unimos el código de área con el número de teléfono
                        String telefonoCompleto =
                            '$codigoTelefono${_telefonoController.text.trim()}';

                        // 2. Unimos el tipo de cédula (V/E) con el número de cédula
                        String cedulaCompleta =
                            '$tipoCedula${_cedulaController.text.trim()}';

                        // 3. Enviamos los datos completos al servicio
                        String? error = await authService.registrarUsuario(
                          email: _emailController.text.trim(),
                          password: _passController.text.trim(),
                          nombre: _nombreController.text.trim(),
                          telefono: telefonoCompleto, // ✅ Dato corregido
                          cedula: cedulaCompleta, // ✅ Dato corregido
                        );

                        if (error == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                '¡Registro exitoso! Bienvenido a CJBARBERSHOP',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );

                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const Cliente(),
                            ),
                            (route) => false,
                          );
                        } else {
                          // 4. ERROR: Mostrar por qué falló (ej: el correo ya existe)
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $error'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    child: Text(
                      'REGISTRARME',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Ya tienes una cuenta?',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          (Navigator.pushReplacementNamed(context, 'Login')),
                      child: Text(
                        'Inicia sesión',
                        style: TextStyle(
                          color: Color.fromARGB(255, 247, 142, 4),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
