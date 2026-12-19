package org.isetn.entities;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;

@Entity
@Table(name = "class_mat")
@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
public class ClassMat {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "school_class_id")
    private SchoolClass schoolClass;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "matiere_id")
    private Matiere matiere;

    private Integer chsm = 45;

    public ClassMat() {
    }

    public ClassMat(SchoolClass schoolClass, Matiere matiere, Integer chsm) {
        this.schoolClass = schoolClass;
        this.matiere = matiere;
        this.chsm = chsm;
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public SchoolClass getSchoolClass() {
        return schoolClass;
    }

    public void setSchoolClass(SchoolClass schoolClass) {
        this.schoolClass = schoolClass;
    }

    public Matiere getMatiere() {
        return matiere;
    }

    public void setMatiere(Matiere matiere) {
        this.matiere = matiere;
    }

    public Integer getChsm() {
        return chsm;
    }

    public void setChsm(Integer chsm) {
        this.chsm = chsm;
    }
}
