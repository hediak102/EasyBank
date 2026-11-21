package com.MonProjet.banque.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

public class ValidationRetraitRequest {
    @NotBlank(message = "Le code de retrait est obligatoire.")
    @Pattern(regexp = "\\d{8}", message = "Le code de retrait doit contenir 8 chiffres.")
    private String codeRetrait;

    public String getCodeRetrait() { return codeRetrait; }
    public void setCodeRetrait(String codeRetrait) { this.codeRetrait = codeRetrait; }
}
