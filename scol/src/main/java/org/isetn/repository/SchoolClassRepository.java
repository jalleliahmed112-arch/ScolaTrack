package org.isetn.repository;

import org.isetn.entities.SchoolClass;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface SchoolClassRepository extends JpaRepository<SchoolClass, Long> {
    List<SchoolClass> findByFormationId(Long formationId);
    List<SchoolClass> findByDepartmentCodDept(Long codDept);

    @Query("SELECT c.id, c.name, c.level, d.nomDept, c.nbrEtud, COUNT(s.id) " +
           "FROM SchoolClass c " +
           "LEFT JOIN c.department d " +
           "LEFT JOIN c.students s " +
           "GROUP BY c.id, c.name, c.level, d.nomDept, c.nbrEtud " +
           "ORDER BY COUNT(s.id) DESC")
    List<Object[]> findClassesWithStudentCount();
}
