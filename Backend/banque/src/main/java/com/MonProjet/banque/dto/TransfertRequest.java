package com.MonProjet.banque.dto;

import java.math.BigDecimal;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public class TransfertRequest {
    @NotBlank(message = "Le compte destinataire est obligatoire.")
    private String nCompteDestination;

    @Size(max = 255, message = "Le motif ne doit pas dépasser 255 caractères.")
    private String motif;

    @NotNull(message = "Le montant est obligatoire.")
    @DecimalMin(value = "0", inclusive = false, message = "Le montant doit être supérieur à zéro.")
    @DecimalMax(value = "10000.00", message = "Le montant ne doit pas dépasser 10000.")
    @Digits(integer = 5, fraction = 2, message = "Le montant doit comporter au maximum deux décimales.")
    private BigDecimal montant;

    public String getNCompteDestination() { return nCompteDestination; }
    public void setNCompteDestination(String nCompteDestination) {
        this.nCompteDestination = nCompteDestination;
    }
    public String getMotif() { return motif; }
    public void setMotif(String motif) { this.motif = motif; }
    public BigDecimal getMontant() { return montant; }
    public void setMontant(BigDecimal montant) { this.montant = montant; }
}
