package com.MonProjet.banque.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;

@Getter
@Builder
@AllArgsConstructor
public class LoginResponse {
    private String role;
    private String identifiant;
    private String nom;
    private String prenom;
}
