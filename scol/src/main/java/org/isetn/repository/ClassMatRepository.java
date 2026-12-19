package org.isetn.repository;

import org.isetn.entities.ClassMat;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface ClassMatRepository extends JpaRepository<ClassMat, Long> {
    List<ClassMat> findBySchoolClass_Id(Long classId);
    Optional<ClassMat> findBySchoolClass_IdAndMatiere_CodMat(Long classId, Long codMat);
}
