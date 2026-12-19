package org.isetn.entities;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;

@Entity
@Table(name = "matieres")
@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
public class Matiere {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long codMat;

    private String intMat;
    private String description;

    public Matiere() {
    }

    public Matiere(Long codMat, String intMat, String description) {
        this.codMat = codMat;
        this.intMat = intMat;
        this.description = description;
    }

    public Matiere(String intMat, String description) {
        this.intMat = intMat;
        this.description = description;
    }

    public Long getCodMat() {
        return codMat;
    }

    public void setCodMat(Long codMat) {
        this.codMat = codMat;
    }

    public String getIntMat() {
        return intMat;
    }

    public void setIntMat(String intMat) {
        this.intMat = intMat;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }
}
