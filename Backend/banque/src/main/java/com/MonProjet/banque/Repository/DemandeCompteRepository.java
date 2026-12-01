package com.MonProjet.banque.Repository;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.DemandeCompte;
import com.MonProjet.banque.Entity.StatutDemande;
import com.MonProjet.banque.Entity.TypeCompte;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface DemandeCompteRepository extends JpaRepository<DemandeCompte, Long> {
    List<DemandeCompte> findByClientOrderByDateCreationDesc(Client client);

    boolean existsByClientCinAndTypeCompteAndStatut(
            String cin, TypeCompte typeCompte, StatutDemande statut);

    List<DemandeCompte> findAllByOrderByDateCreationDesc();
}
