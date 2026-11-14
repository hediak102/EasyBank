package com.MonProjet.banque.Entity;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.concurrent.ThreadLocalRandom;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;

@Entity
@Table(name = "compte")
public class Compte {
    @Id
    @Column(name = "n_compte", length = 12)
    private String nCompte;

    @Column(nullable = false, precision = 15, scale = 2)
    private BigDecimal solde = BigDecimal.ZERO;

    @Enumerated(EnumType.STRING)
    @Column(name = "type_compte", nullable = false, length = 20)
    private TypeCompte typeCompte;

    @Column(name = "date_creation", nullable = false, updatable = false)
    private LocalDateTime dateCreation;

    @ManyToOne
    @JoinColumn(name = "cin_client", referencedColumnName = "cin", nullable = false)
    private Client client;

    @PrePersist
    protected void onCreate() {
        dateCreation = LocalDateTime.now();
        if (nCompte == null) {
            nCompte = String.format("%012d",
                    ThreadLocalRandom.current().nextLong(100_000_000_000L, 1_000_000_000_000L));
        }
        if (solde == null) {
            solde = BigDecimal.ZERO;
        }
    }

    public String getNCompte() { return nCompte; }
    public void setNCompte(String nCompte) { this.nCompte = nCompte; }
    public BigDecimal getSolde() { return solde; }
    public void setSolde(BigDecimal solde) { this.solde = solde; }
    public TypeCompte getTypeCompte() { return typeCompte; }
    public void setTypeCompte(TypeCompte typeCompte) { this.typeCompte = typeCompte; }
    public LocalDateTime getDateCreation() { return dateCreation; }
    public Client getClient() { return client; }
    public void setClient(Client client) { this.client = client; }
}
