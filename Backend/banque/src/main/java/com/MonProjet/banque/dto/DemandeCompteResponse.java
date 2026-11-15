package com.MonProjet.banque.dto;

import java.time.LocalDateTime;

import com.MonProjet.banque.Entity.StatutDemande;
import com.MonProjet.banque.Entity.TypeCompte;
import lombok.Builder;
import lombok.Getter;

@Getter
@Builder
public class DemandeCompteResponse {
    private Long id;
    private TypeCompte typeCompte;
    private StatutDemande statut;
    private LocalDateTime dateCreation;
}
