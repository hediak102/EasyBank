package com.MonProjet.banque.dto;

import java.math.BigDecimal;

import com.MonProjet.banque.Entity.TypeCompte;

public class CompteResponse {
    private final String nCompte;
    private final TypeCompte typeCompte;
    private final BigDecimal solde;

    public CompteResponse(String nCompte, TypeCompte typeCompte, BigDecimal solde) {
        this.nCompte = nCompte;
        this.typeCompte = typeCompte;
        this.solde = solde;
    }

    public String getNCompte() { return nCompte; }
    public TypeCompte getTypeCompte() { return typeCompte; }
    public BigDecimal getSolde() { return solde; }
}
