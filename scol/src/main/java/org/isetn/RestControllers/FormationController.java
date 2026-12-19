
package org.isetn.RestControllers;

import java.util.List;
import org.isetn.entities.Formation;
import org.isetn.repository.FormationRepository;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping({"/formations", "/api/formations"})
@CrossOrigin(origins = "*")
public class FormationController {

    private final FormationRepository repository;

    public FormationController(FormationRepository repository) {
        this.repository = repository;
    }

    @GetMapping
    public List<Formation> getAll() {
        return repository.findAll();
    }

    @PostMapping
    public Formation add(@RequestBody Formation formation) {
        formation.setId(null);
        return repository.save(formation);
    }

    @PutMapping("/{id}")
    public Formation update(@PathVariable Long id,
                            @RequestBody Formation formation) {
        Formation old = repository.findById(id)
                .orElseThrow(() -> new RuntimeException("Formation introuvable"));

        old.setTitle(formation.getTitle() != null ? formation.getTitle() : formation.getNom());
        old.setDescription(formation.getDescription());

        return repository.save(old);
    }

    @DeleteMapping("/{id}")
    public void delete(@PathVariable Long id) {
        repository.deleteById(id);
    }
}
