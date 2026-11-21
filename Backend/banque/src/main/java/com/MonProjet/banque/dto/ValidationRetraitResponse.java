package com.MonProjet.banque.dto;

import java.math.BigDecimal;

public class ValidationRetraitResponse {
    private final boolean autorise;
    private final String message;
    private final String reference;
    private final BigDecimal montant;

    public ValidationRetraitResponse(
            boolean autorise, String message, String reference, BigDecimal montant) {
        this.autorise = autorise;
        this.message = message;
        this.reference = reference;
        this.montant = montant;
    }

    public boolean isAutorise() { return autorise; }
    public String getMessage() { return message; }
    public String getReference() { return reference; }
    public BigDecimal getMontant() { return montant; }
}
