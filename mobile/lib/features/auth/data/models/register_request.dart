class RegisterRequest {
  final String firstName;
  final String lastName;
  final String email;
  final String password;
  final String phone;
  final String cin;
  final String birthDate;
  final String address;

  RegisterRequest({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
    required this.phone,
    required this.cin,
    required this.birthDate,
    required this.address,
  });

  Map<String, dynamic> toJson() {
    return {
      'nom': lastName,
      'prenom': firstName,
      'email': email,
      'motDePasse': password,
      'telephone': phone,
      'cin': cin,
      'dateNaissance': birthDate,
      'adresse': address,
    };
  }

  Map<String, dynamic> toLegacyJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'password': password,
      'phone': phone,
      'cin': cin,
      'birthDate': birthDate,
      'address': address,
    };
  }
}
