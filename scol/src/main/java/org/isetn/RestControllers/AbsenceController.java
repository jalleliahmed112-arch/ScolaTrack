package org.isetn.RestControllers;

import org.isetn.entities.Absence;
import org.isetn.entities.Matiere;
import org.isetn.entities.Student;
import org.isetn.repository.AbsenceRepository;
import org.isetn.repository.MatiereRepository;
import org.isetn.repository.StudentRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.*;

@RestController
@RequestMapping("/api/absences")
@CrossOrigin(origins = "*")
public class AbsenceController {

    @Autowired
    private AbsenceRepository absenceRepository;

    @Autowired
    private MatiereRepository matiereRepository;

    @Autowired
    private StudentRepository studentRepository;

    @GetMapping
    public List<Absence> getAllAbsences() {
        return absenceRepository.findAll();
    }

    @GetMapping("/student/{studentId}")
    public List<Absence> getAbsencesByStudent(@PathVariable Long studentId) {
        return absenceRepository.findByStudentId(studentId);
    }

    @GetMapping("/check-existing")
    public List<Absence> getExistingAbsences(
            @RequestParam Long codMat,
            @RequestParam String dateA) {
        return absenceRepository.findByMatiere_CodMatAndDateA(codMat, dateA);
    }

    @PostMapping("/prevision")
    public ResponseEntity<Map<String, Object>> saveAbsencePrevision(@RequestBody Map<String, Object> payload) {
        Map<String, Object> response = new HashMap<>();

        if (!payload.containsKey("codMat") || !payload.containsKey("dateA") || !payload.containsKey("records")) {
            response.put("success", false);
            response.put("message", "Champs obligatoires manquants: codMat, dateA, records.");
            return ResponseEntity.badRequest().body(response);
        }

        Long codMat = ((Number) payload.get("codMat")).longValue();
        String dateA = payload.get("dateA").toString().trim();
        List<Map<String, Object>> records = (List<Map<String, Object>>) payload.get("records");

        if (dateA.isEmpty()) {
            response.put("success", false);
            response.put("message", "La date est obligatoire.");
            return ResponseEntity.badRequest().body(response);
        }

        Matiere matiere = matiereRepository.findById(codMat)
                .orElse(null);
        if (matiere == null) {
            response.put("success", false);
            response.put("message", "Matière introuvable avec le code: " + codMat);
            return ResponseEntity.badRequest().body(response);
        }

        int savedCount = 0;
        int updatedCount = 0;

        for (Map<String, Object> rec : records) {
            if (!rec.containsKey("studentId") || rec.get("studentId") == null) continue;
            Long studentId = ((Number) rec.get("studentId")).longValue();

            Double nha = 0.0;
            if (rec.get("nha") != null) {
                try {
                    nha = Double.parseDouble(rec.get("nha").toString());
                } catch (Exception ignored) {}
            }

            // NHA must be >= 0
            if (nha < 0) {
                nha = 0.0;
            }

            Optional<Absence> existingOpt = absenceRepository
                    .findFirstByStudent_IdAndMatiere_CodMatAndDateA(studentId, codMat, dateA);

            if (existingOpt.isPresent()) {
                Absence existing = existingOpt.get();
                existing.setNha(nha);
                absenceRepository.save(existing);
                updatedCount++;
            } else if (nha > 0) {
                Student student = studentRepository.findById(studentId).orElse(null);
                if (student != null) {
                    Absence newAbsence = new Absence(dateA, nha, student, matiere);
                    absenceRepository.save(newAbsence);
                    savedCount++;
                }
            }
        }

        response.put("success", true);
        response.put("savedCount", savedCount);
        response.put("updatedCount", updatedCount);
        response.put("message", "Absences enregistrées (" + savedCount + " créées, " + updatedCount + " mises à jour).");
        return ResponseEntity.ok(response);
    }

    @GetMapping("/summary/{studentId}")
    public List<Map<String, Object>> getAbsenceSummaryByStudent(@PathVariable Long studentId) {
        List<Absence> absences = absenceRepository.findByStudentId(studentId);
        Map<String, Double> summaryMap = new HashMap<>();

        for (Absence a : absences) {
            if (a.getMatiere() != null) {
                String codeMat = a.getMatiere().getIntMat();
                summaryMap.put(codeMat, summaryMap.getOrDefault(codeMat, 0.0) + (a.getNha() != null ? a.getNha() : 0.0));
            }
        }

        List<Map<String, Object>> result = new ArrayList<>();
        for (Map.Entry<String, Double> entry : summaryMap.entrySet()) {
            Map<String, Object> item = new HashMap<>();
            item.put("codMat", entry.getKey());
            item.put("totalNha", entry.getValue());
            result.add(item);
        }
        return result;
    }

    @PostMapping
    public Absence createAbsence(@RequestBody Absence absence) {
        return absenceRepository.save(absence);
    }

    @PutMapping("/{id}")
    public ResponseEntity<Absence> updateAbsence(@PathVariable Long id, @RequestBody Absence absenceDetails) {
        return absenceRepository.findById(id).map(absence -> {
            absence.setDateA(absenceDetails.getDateA());
            absence.setNha(absenceDetails.getNha());
            absence.setStudent(absenceDetails.getStudent());
            absence.setMatiere(absenceDetails.getMatiere());
            Absence updatedAbsence = absenceRepository.save(absence);
            return ResponseEntity.ok(updatedAbsence);
        }).orElse(ResponseEntity.notFound().build());
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteAbsence(@PathVariable Long id) {
        if (absenceRepository.existsById(id)) {
            absenceRepository.deleteById(id);
            return ResponseEntity.ok().build();
        }
        return ResponseEntity.notFound().build();
    }
}
