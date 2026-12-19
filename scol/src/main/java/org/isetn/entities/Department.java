package org.isetn.entities;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "departments")
@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
public class Department {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long codDept;

    private String nomDept;

    @OneToMany(mappedBy = "department", cascade = CascadeType.ALL)
    @JsonIgnore
    private List<SchoolClass> schoolClasses = new ArrayList<>();

    public Department() {
    }

    public Department(Long codDept, String nomDept) {
        this.codDept = codDept;
        this.nomDept = nomDept;
    }

    public Department(String nomDept) {
        this.nomDept = nomDept;
    }

    public Long getCodDept() {
        return codDept;
    }

    public void setCodDept(Long codDept) {
        this.codDept = codDept;
    }

    public String getNomDept() {
        return nomDept;
    }

    public void setNomDept(String nomDept) {
        this.nomDept = nomDept;
    }

    public List<SchoolClass> getSchoolClasses() {
        return schoolClasses;
    }

    public void setSchoolClasses(List<SchoolClass> schoolClasses) {
        this.schoolClasses = schoolClasses;
    }
}
