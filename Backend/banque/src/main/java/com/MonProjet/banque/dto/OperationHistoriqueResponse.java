package com.MonProjet.banque.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.MonProjet.banque.Entity.StatutTransaction;
import com.MonProjet.banque.Entity.TypeTransaction;

public class OperationHistoriqueResponse {
    private final String reference;
    private final TypeTransaction type;
    private final BigDecimal montant;
    private final String motif;
    private final LocalDateTime date;
    private final StatutTransaction statut;
    private final String compteSource;
    private final String compteDestination;

    public OperationHistoriqueResponse(
            String reference,
            TypeTransaction type,
            BigDecimal montant,
            String motif,
            LocalDateTime date,
            StatutTransaction statut,
            String compteSource,
            String compteDestination) {
        this.reference = reference;
        this.type = type;
        this.montant = montant;
        this.motif = motif;
        this.date = date;
        this.statut = statut;
        this.compteSource = compteSource;
        this.compteDestination = compteDestination;
    }

    public String getReference() { return reference; }
    public TypeTransaction getType() { return type; }
    public BigDecimal getMontant() { return montant; }
    public String getMotif() { return motif; }
    public LocalDateTime getDate() { return date; }
    public StatutTransaction getStatut() { return statut; }
    public String getCompteSource() { return compteSource; }
    public String getCompteDestination() { return compteDestination; }
}
