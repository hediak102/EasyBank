package com.MonProjet.banque.Entity;

import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "client")
@NoArgsConstructor
public class Client extends Utilisateur {
    // Pas de champ propre pour l'instant.
    // Plus tard : relation avec la liste des comptes (Compte).
}