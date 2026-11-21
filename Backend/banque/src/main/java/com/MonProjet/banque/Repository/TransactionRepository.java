package com.MonProjet.banque.Repository;

import java.time.LocalDateTime;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.MonProjet.banque.Entity.Transaction;
import com.MonProjet.banque.Entity.TypeTransaction;

@Repository
public interface TransactionRepository extends JpaRepository<Transaction, Long> {
    @Query("""
            SELECT t FROM Transaction t
            LEFT JOIN t.compteSource source
            LEFT JOIN t.compteDestination destination
            WHERE (destination IS NOT NULL AND destination.client.cin = :cin
                   OR source IS NOT NULL AND source.client.cin = :cin)
              AND (:nCompte IS NULL OR
                   (source IS NOT NULL AND source.nCompte = :nCompte)
                   OR (destination IS NOT NULL AND destination.nCompte = :nCompte))
              AND (:type IS NULL OR t.type = :type)
              AND (:dateDebut IS NULL OR t.date >= :dateDebut)
              AND (:dateFin IS NULL OR t.date < :dateFin)
            ORDER BY t.date DESC
            """)
    List<Transaction> rechercherHistoriqueClient(
            @Param("cin") String cin,
            @Param("nCompte") String nCompte,
            @Param("type") TypeTransaction type,
            @Param("dateDebut") LocalDateTime dateDebut,
            @Param("dateFin") LocalDateTime dateFin);
}
