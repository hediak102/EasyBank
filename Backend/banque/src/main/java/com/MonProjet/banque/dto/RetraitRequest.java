package com.MonProjet.banque.dto;

import java.math.BigDecimal;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;

public class RetraitRequest {
    @NotNull(message = "Le montant est obligatoire.")
    @DecimalMin(value = "0", inclusive = false, message = "Le montant doit être supérieur à zéro.")
    @DecimalMax(value = "10000.00", message = "Le montant ne doit pas dépasser 10000.")
    @Digits(integer = 5, fraction = 2, message = "Le montant doit comporter au maximum deux décimales.")
    private BigDecimal montant;

    public BigDecimal getMontant() { return montant; }
    public void setMontant(BigDecimal montant) { this.montant = montant; }
}
