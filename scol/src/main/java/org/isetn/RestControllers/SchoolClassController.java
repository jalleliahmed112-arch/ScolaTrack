package org.isetn.RestControllers;

import org.isetn.entities.ClassMat;
import org.isetn.entities.Matiere;
import org.isetn.entities.SchoolClass;
import org.isetn.repository.ClassMatRepository;
import org.isetn.repository.MatiereRepository;
import org.isetn.repository.SchoolClassRepository;
import org.isetn.repository.StudentRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.*;

@RestController
@RequestMapping("/api/schoolclasses")
@CrossOrigin(origins = "*")
public class SchoolClassController {

    @Autowired
    private SchoolClassRepository schoolClassRepository;

    @Autowired
    private ClassMatRepository classMatRepository;

    @Autowired
    private MatiereRepository matiereRepository;

    @Autowired
    private StudentRepository studentRepository;

    @GetMapping
    public List<SchoolClass> getAllSchoolClasses() {
        return schoolClassRepository.findAll();
    }

    @GetMapping("/{id}")
    public ResponseEntity<SchoolClass> getSchoolClassById(@PathVariable Long id) {
        return schoolClassRepository.findById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/{classId}/matieres")
    public List<Map<String, Object>> getMatieresByClass(@PathVariable Long classId) {
        List<ClassMat> classMats = classMatRepository.findBySchoolClass_Id(classId);
        List<Map<String, Object>> results = new ArrayList<>();

        if (!classMats.isEmpty()) {
            for (ClassMat cm : classMats) {
                if (cm.getMatiere() != null) {
                    Map<String, Object> map = new HashMap<>();
                    map.put("classMatId", cm.getId());
                    map.put("codMat", cm.getMatiere().getCodMat());
                    map.put("intMat", cm.getMatiere().getIntMat());
                    map.put("description", cm.getMatiere().getDescription());
                    map.put("chsm", cm.getChsm() != null ? cm.getChsm() : 45);
                    results.add(map);
                }
            }
        } else {
            // Fallback: if no specific ClassMat entries, return all matieres with default 45h CHSM
            List<Matiere> allMatieres = matiereRepository.findAll();
            for (Matiere m : allMatieres) {
                Map<String, Object> map = new HashMap<>();
                map.put("codMat", m.getCodMat());
                map.put("intMat", m.getIntMat());
                map.put("description", m.getDescription());
                map.put("chsm", 45);
                results.add(map);
            }
        }
        return results;
    }

    @GetMapping("/stats/max-students")
    public ResponseEntity<Map<String, Object>> getClassesWithStudentStats() {
        List<Object[]> rows = schoolClassRepository.findClassesWithStudentCount();
        List<Map<String, Object>> classList = new ArrayList<>();

        long maxCount = 0;
        for (Object[] row : rows) {
            long count = row[5] != null ? ((Number) row[5]).longValue() : 0L;
            if (count > maxCount) {
                maxCount = count;
            }
        }

        for (Object[] row : rows) {
            Map<String, Object> item = new HashMap<>();
            Long id = row[0] != null ? ((Number) row[0]).longValue() : 0L;
            String name = row[1] != null ? row[1].toString() : "";
            String level = row[2] != null ? row[2].toString() : "";
            String departmentName = row[3] != null ? row[3].toString() : "N/A";
            Integer currentNbrEtud = row[4] != null ? ((Number) row[4]).intValue() : 0;
            Long realCount = row[5] != null ? ((Number) row[5]).longValue() : 0L;

            item.put("id", id);
            item.put("name", name);
            item.put("level", level);
            item.put("departmentName", departmentName);
            item.put("currentNbrEtud", currentNbrEtud);
            item.put("realCount", realCount);
            item.put("isMax", realCount > 0 && realCount == maxCount);

            classList.add(item);
        }

        Map<String, Object> response = new HashMap<>();
        response.put("classes", classList);
        response.put("maxRealCount", maxCount);

        return ResponseEntity.ok(response);
    }

    @PutMapping("/{id}/update-effectif")
    public ResponseEntity<Map<String, Object>> updateClassEffectif(@PathVariable Long id) {
        return schoolClassRepository.findById(id).map(schoolClass -> {
            long realCount = studentRepository.countBySchoolClass_Id(id);
            schoolClass.setNbrEtud((int) realCount);
            SchoolClass saved = schoolClassRepository.save(schoolClass);

            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", "L'effectif de la classe " + saved.getName() + " a été mis à jour à " + realCount + " étudiants.");
            response.put("class", saved);
            return ResponseEntity.ok(response);
        }).orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/department/{departmentId}")
    public List<SchoolClass> getSchoolClassesByDepartment(@PathVariable Long departmentId) {
        return schoolClassRepository.findByDepartmentCodDept(departmentId);
    }

    @GetMapping("/formation/{formationId}")
    public List<SchoolClass> getSchoolClassesByFormation(@PathVariable Long formationId) {
        return schoolClassRepository.findByFormationId(formationId);
    }

    @PostMapping
    public SchoolClass createSchoolClass(@RequestBody SchoolClass schoolClass) {
        return schoolClassRepository.save(schoolClass);
    }

    @PutMapping("/{id}")
    public ResponseEntity<SchoolClass> updateSchoolClass(@PathVariable Long id, @RequestBody SchoolClass schoolClassDetails) {
        return schoolClassRepository.findById(id).map(schoolClass -> {
            schoolClass.setName(schoolClassDetails.getName());
            schoolClass.setLevel(schoolClassDetails.getLevel());
            schoolClass.setDepartment(schoolClassDetails.getDepartment());
            schoolClass.setFormation(schoolClassDetails.getFormation());
            SchoolClass updatedClass = schoolClassRepository.save(schoolClass);
            return ResponseEntity.ok(updatedClass);
        }).orElse(ResponseEntity.notFound().build());
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteSchoolClass(@PathVariable Long id) {
        if (schoolClassRepository.existsById(id)) {
            schoolClassRepository.deleteById(id);
            return ResponseEntity.ok().build();
        }
        return ResponseEntity.notFound().build();
    }
}
