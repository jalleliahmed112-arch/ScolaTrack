package org.isetn;

import org.isetn.entities.*;
import org.isetn.repository.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;

@Component
public class DataInitializer implements CommandLineRunner {

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private DepartmentRepository departmentRepository;

    @Autowired
    private SchoolClassRepository schoolClassRepository;

    @Autowired
    private StudentRepository studentRepository;

    @Autowired
    private MatiereRepository matiereRepository;

    @Autowired
    private AbsenceRepository absenceRepository;

    @Autowired
    private ClassMatRepository classMatRepository;

    @Override
    public void run(String... args) throws Exception {
        // Users for login as requested in TP7.pdf
        if (userRepository.count() == 0) {
            userRepository.save(new User("admin", "admin@gmail.com", "admin", "Admin"));
            userRepository.save(new User("foulen", "foulen@gmail.com", "foulen", "Student"));
        }

        // Departments
        if (departmentRepository.count() == 0) {
            Department deptTI = departmentRepository.save(new Department("TI"));
            Department deptDSI = departmentRepository.save(new Department("DSI"));

            // Classes
            SchoolClass classDSI33 = schoolClassRepository.save(new SchoolClass("DSI33", "3rd Year", deptTI, null));
            SchoolClass classDSI31 = schoolClassRepository.save(new SchoolClass("DSI31", "3rd Year", deptDSI, null));

            // Students as described in Suite TP7.pdf (E1: Ben Foulen1 Foulen1)
            Student e1 = new Student();
            e1.setNce("E1");
            e1.setFirstName("Ben Foulen1");
            e1.setLastName("Foulen1");
            e1.setEmail("foulen1@isetn.tn");
            e1.setRegistrationNumber("2025001");
            e1.setDateNais("2003-05-15");
            e1.setLieuNais("Nabeul");
            e1.setSchoolClass(classDSI33);
            studentRepository.save(e1);

            Student e2 = new Student();
            e2.setNce("E2");
            e2.setFirstName("Salah");
            e2.setLastName("Ben Ahmed");
            e2.setEmail("salah@isetn.tn");
            e2.setRegistrationNumber("2025002");
            e2.setDateNais("2003-08-20");
            e2.setLieuNais("Tunis");
            e2.setSchoolClass(classDSI33);
            studentRepository.save(e2);

            // Matieres
            Matiere m1 = matiereRepository.save(new Matiere("AFCP", "Architecture et Framework Cross-Platform"));
            Matiere m2 = matiereRepository.save(new Matiere("SOA", "Services Oriented Architecture"));
            Matiere m3 = matiereRepository.save(new Matiere("DEV_MOBILE", "Développement Mobile avancé"));

            // Absences for E1 as in example in Suite TP7.pdf
            absenceRepository.save(new Absence("11-11-2025", 1.5, e1, m1));
            absenceRepository.save(new Absence("04-10-2025", 4.5, e1, m1));
            absenceRepository.save(new Absence("20-10-2025", 1.5, e1, m2));
            absenceRepository.save(new Absence("23-10-2025", 3.0, e1, m2));
            absenceRepository.save(new Absence("16-10-2025", 3.0, e1, m2));

            // ClassMat associations with CHSM
            if (classMatRepository.count() == 0) {
                classMatRepository.save(new ClassMat(classDSI33, m1, 45)); // AFCP 45h
                classMatRepository.save(new ClassMat(classDSI33, m2, 45)); // SOA 45h
                classMatRepository.save(new ClassMat(classDSI33, m3, 30)); // DEV_MOBILE 30h
                classMatRepository.save(new ClassMat(classDSI31, m1, 45));
                classMatRepository.save(new ClassMat(classDSI31, m2, 45));
            }
        }
    }
}
