class User {
  final int? id;
  final String username;
  final String email;
  final String password;
  final String role;

  User({
    this.id,
    required this.username,
    required this.email,
    required this.password,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      password: json['password'] ?? '',
      role: json['role'] ?? 'User',
    );
  }

  factory User.fromMap(Map<String, dynamic> map) => User.fromJson(map);

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'username': username,
      'email': email,
      'password': password,
      'role': role,
    };
  }
}

class Department {
  final int id;
  final String nomDept;

  Department({required this.id, required this.nomDept});

  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(
      id: json['codDept'] ?? json['id'] ?? 0,
      nomDept: json['nomDept'] ?? '',
    );
  }
}

class SchoolClass {
  final int id;
  final String name;
  final String level;
  final int? departmentId;

  SchoolClass({
    required this.id,
    required this.name,
    required this.level,
    this.departmentId,
  });

  factory SchoolClass.fromJson(Map<String, dynamic> json) {
    return SchoolClass(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      level: json['level'] ?? '',
      departmentId: json['department'] != null ? json['department']['codDept'] : null,
    );
  }
}

class Student {
  final int? id;
  final String nce;
  final String firstName;
  final String lastName;
  final String email;
  final String registrationNumber;
  final String dateNais;
  final String lieuNais;
  final int? schoolClassId;

  Student({
    this.id,
    this.nce = '',
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.registrationNumber,
    this.dateNais = '',
    this.lieuNais = '',
    this.schoolClassId,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'],
      nce: json['nce'] ?? json['registrationNumber'] ?? 'E${json['id'] ?? ''}',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      email: json['email'] ?? '',
      registrationNumber: json['registrationNumber'] ?? '',
      dateNais: json['dateNais'] ?? '',
      lieuNais: json['lieuNais'] ?? '',
      schoolClassId: json['schoolClass'] != null ? json['schoolClass']['id'] : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'nce': nce,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'registrationNumber': registrationNumber,
      'dateNais': dateNais,
      'lieuNais': lieuNais,
      if (schoolClassId != null) 'schoolClass': {'id': schoolClassId},
    };
  }
}

class Matiere {
  final int id;
  final String intMat;
  final String description;

  Matiere({
    required this.id,
    required this.intMat,
    required this.description,
  });

  factory Matiere.fromJson(Map<String, dynamic> json) {
    return Matiere(
      id: json['codMat'] ?? json['id'] ?? 0,
      intMat: json['intMat'] ?? '',
      description: json['description'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'codMat': id,
      'intMat': intMat,
      'description': description,
    };
  }
}

class Absence {
  final int? id;
  final String dateA;
  final double nha;
  final Student? student;
  final Matiere? matiere;

  Absence({
    this.id,
    required this.dateA,
    required this.nha,
    this.student,
    this.matiere,
  });

  factory Absence.fromJson(Map<String, dynamic> json) {
    return Absence(
      id: json['id'],
      dateA: json['dateA'] ?? '',
      nha: (json['nha'] as num?)?.toDouble() ?? 0.0,
      student: json['student'] != null ? Student.fromJson(json['student']) : null,
      matiere: json['matiere'] != null ? Matiere.fromJson(json['matiere']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'dateA': dateA,
      'nha': nha,
      if (student != null) 'student': {'id': student!.id},
      if (matiere != null) 'matiere': {'codMat': matiere!.id},
    };
  }
}

class AbsenceSummary {
  final String codMat;
  final double totalNha;

  AbsenceSummary({required this.codMat, required this.totalNha});

  factory AbsenceSummary.fromJson(Map<String, dynamic> json) {
    return AbsenceSummary(
      codMat: json['codMat'] ?? '',
      totalNha: (json['totalNha'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
