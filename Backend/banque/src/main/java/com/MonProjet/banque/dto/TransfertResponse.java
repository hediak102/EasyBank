package com.MonProjet.banque.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.MonProjet.banque.Entity.StatutTransaction;
import com.MonProjet.banque.Entity.TypeTransaction;

public class TransfertResponse {
    private final String reference;
    private final TypeTransaction type;
    private final BigDecimal montant;
    private final String motif;
    private final BigDecimal nouveauSolde;
    private final String compteDestination;
    private final LocalDateTime date;
    private final StatutTransaction statut;

    public TransfertResponse(
            String reference,
            TypeTransaction type,
            BigDecimal montant,
            String motif,
            BigDecimal nouveauSolde,
            String compteDestination,
            LocalDateTime date,
            StatutTransaction statut) {
        this.reference = reference;
        this.type = type;
        this.montant = montant;
        this.motif = motif;
        this.nouveauSolde = nouveauSolde;
        this.compteDestination = compteDestination;
        this.date = date;
        this.statut = statut;
    }

    public String getReference() { return reference; }
    public TypeTransaction getType() { return type; }
    public BigDecimal getMontant() { return montant; }
    public String getMotif() { return motif; }
    public BigDecimal getNouveauSolde() { return nouveauSolde; }
    public String getCompteDestination() { return compteDestination; }
    public LocalDateTime getDate() { return date; }
    public StatutTransaction getStatut() { return statut; }
}
