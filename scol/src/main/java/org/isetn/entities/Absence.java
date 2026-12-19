package org.isetn.entities;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;

@Entity
@Table(name = "absences")
@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
public class Absence {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String dateA;
    private Double nha;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "student_id")
    private Student student;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "matiere_id")
    private Matiere matiere;

    public Absence() {
    }

    public Absence(Long id, String dateA, Double nha, Student student, Matiere matiere) {
        this.id = id;
        this.dateA = dateA;
        this.nha = nha;
        this.student = student;
        this.matiere = matiere;
    }

    public Absence(String dateA, Double nha, Student student, Matiere matiere) {
        this.dateA = dateA;
        this.nha = nha;
        this.student = student;
        this.matiere = matiere;
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public String getDateA() {
        return dateA;
    }

    public void setDateA(String dateA) {
        this.dateA = dateA;
    }

    public Double getNha() {
        return nha;
    }

    public void setNha(Double nha) {
        this.nha = nha;
    }

    public Student getStudent() {
        return student;
    }

    public void setStudent(Student student) {
        this.student = student;
    }

    public Matiere getMatiere() {
        return matiere;
    }

    public void setMatiere(Matiere matiere) {
        this.matiere = matiere;
    }
}
