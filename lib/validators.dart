final _email = RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

bool isValidEmailAddress(String email) => _email.hasMatch(email.trim());

bool isValidPasswordLength(String password) => password.length >= 6;
