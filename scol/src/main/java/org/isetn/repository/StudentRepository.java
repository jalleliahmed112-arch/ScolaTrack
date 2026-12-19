
package org.isetn.repository;

import java.util.List;
import org.isetn.entities.Student;
import org.springframework.data.jpa.repository.JpaRepository;

public interface StudentRepository
        extends JpaRepository<Student, Long> {

    List<Student> findBySchoolClass_Id(Long classId);
    long countBySchoolClass_Id(Long classId);
}
