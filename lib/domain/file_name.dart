bool isValidFileName(String name) => !(name.trim().isEmpty ||
    name == '.' || name == '..' ||
    name.contains('/') || name.contains(r'\\') ||
    name.contains(String.fromCharCode(0)));
