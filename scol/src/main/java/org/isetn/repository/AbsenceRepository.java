package org.isetn.repository;

import org.isetn.entities.Absence;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface AbsenceRepository extends JpaRepository<Absence, Long> {
    List<Absence> findByStudentId(Long studentId);
    Optional<Absence> findFirstByStudent_IdAndMatiere_CodMatAndDateA(Long studentId, Long codMat, String dateA);
    List<Absence> findByMatiere_CodMatAndDateA(Long codMat, String dateA);
}
