package com.MonProjet.banque.Repository;

import com.MonProjet.banque.Entity.DemandeCompte;
import com.MonProjet.banque.Entity.StatutDemande;
import com.MonProjet.banque.Entity.TypeCompte;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DemandeCompteRepository extends JpaRepository<DemandeCompte, Long> {
    boolean existsByClientCinAndTypeCompteAndStatut(
            String cin, TypeCompte typeCompte, StatutDemande statut);
}
