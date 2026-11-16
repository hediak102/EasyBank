package com.MonProjet.banque.dto;

import java.time.LocalDate;
import java.time.LocalDateTime;

import com.MonProjet.banque.Entity.DemandeCompte;
import com.MonProjet.banque.Entity.StatutDemande;
import com.MonProjet.banque.Entity.TypeCompte;
import lombok.Builder;
import lombok.Getter;

@Getter
@Builder
public class AdminDemandeCompteResponse {
    private Long id;
    private TypeCompte typeCompte;
    private StatutDemande statut;
    private LocalDateTime dateCreation;
    private String nom;
    private String prenom;
    private LocalDate dateNaissance;
    private String email;
    private String telephone;
    private String adresse;

    public static AdminDemandeCompteResponse from(DemandeCompte demande) {
        var client = demande.getClient();
        return AdminDemandeCompteResponse.builder()
                .id(demande.getId())
                .typeCompte(demande.getTypeCompte())
                .statut(demande.getStatut())
                .dateCreation(demande.getDateCreation())
                .nom(client.getNom())
                .prenom(client.getPrenom())
                .dateNaissance(client.getDateNaissance())
                .email(client.getEmail())
                .telephone(client.getTelephone())
                .adresse(client.getAdresse())
                .build();
    }
}
