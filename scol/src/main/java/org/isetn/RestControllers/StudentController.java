
package org.isetn.RestControllers;

import java.util.List;

import org.isetn.entities.Student;
import org.isetn.entities.SchoolClass;
import org.isetn.repository.StudentRepository;
import org.isetn.repository.SchoolClassRepository;

import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping({"/students", "/api/students"})
@CrossOrigin(origins = "*")
public class StudentController {

    private final StudentRepository studentRepository;
    private final SchoolClassRepository classRepository;

    public StudentController(StudentRepository studentRepository,
                             SchoolClassRepository classRepository) {
        this.studentRepository = studentRepository;
        this.classRepository = classRepository;
    }

    @GetMapping
    public List<Student> getAll() {
        return studentRepository.findAll();
    }

    @GetMapping("/class/{classId}")
    public List<Student> getByClass(@PathVariable Long classId) {
        return studentRepository.findBySchoolClass_Id(classId);
    }

    @PostMapping
    public Student add(@RequestBody Student student) {
        if (student.getSchoolClass() != null
                && student.getSchoolClass().getId() != null) {
            SchoolClass schoolClass = classRepository
                    .findById(student.getSchoolClass().getId())
                    .orElseThrow(() ->
                            new RuntimeException("Classe introuvable"));

            student.setSchoolClass(schoolClass);
        } else {
            student.setSchoolClass(null);
        }

        student.setId(null);
        return studentRepository.save(student);
    }

    @PutMapping("/{id}")
    public Student update(@PathVariable Long id,
                          @RequestBody Student student) {
        Student old = studentRepository.findById(id)
                .orElseThrow(() ->
                        new RuntimeException("Étudiant introuvable"));

        String lastName = student.getLastName() != null ? student.getLastName() : student.getNom();
        String firstName = student.getFirstName() != null ? student.getFirstName() : student.getPrenom();

        if (lastName != null) old.setLastName(lastName);
        if (firstName != null) old.setFirstName(firstName);
        if (student.getEmail() != null) old.setEmail(student.getEmail());
        if (student.getNce() != null) old.setNce(student.getNce());
        if (student.getRegistrationNumber() != null) old.setRegistrationNumber(student.getRegistrationNumber());
        if (student.getDateNais() != null) old.setDateNais(student.getDateNais());
        if (student.getLieuNais() != null) old.setLieuNais(student.getLieuNais());

        if (student.getSchoolClass() != null
                && student.getSchoolClass().getId() != null) {
            SchoolClass schoolClass = classRepository
                    .findById(student.getSchoolClass().getId())
                    .orElseThrow(() ->
                            new RuntimeException("Classe introuvable"));

            old.setSchoolClass(schoolClass);
        }

        return studentRepository.save(old);
    }

    @DeleteMapping("/{id}")
    public void delete(@PathVariable Long id) {
        studentRepository.deleteById(id);
    }
}
