package com.MonProjet.banque.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.MonProjet.banque.Entity.StatutTransaction;
import com.MonProjet.banque.Entity.TypeTransaction;

public class DepotResponse {
    private final String reference;
    private final TypeTransaction type;
    private final BigDecimal montant;
    private final BigDecimal nouveauSolde;
    private final LocalDateTime date;
    private final StatutTransaction statut;

    public DepotResponse(
            String reference,
            TypeTransaction type,
            BigDecimal montant,
            BigDecimal nouveauSolde,
            LocalDateTime date,
            StatutTransaction statut) {
        this.reference = reference;
        this.type = type;
        this.montant = montant;
        this.nouveauSolde = nouveauSolde;
        this.date = date;
        this.statut = statut;
    }

    public String getReference() { return reference; }
    public TypeTransaction getType() { return type; }
    public BigDecimal getMontant() { return montant; }
    public BigDecimal getNouveauSolde() { return nouveauSolde; }
    public LocalDateTime getDate() { return date; }
    public StatutTransaction getStatut() { return statut; }
}
