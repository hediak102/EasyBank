package com.MonProjet.banque.Repository;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import jakarta.persistence.LockModeType;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.Compte;

@Repository
public interface CompteRepository extends JpaRepository<Compte, String> {
    List<Compte> findByClient(Client client);

    @Query("SELECT c FROM Compte c WHERE c.nCompte = :nCompte")
    Optional<Compte> findByNCompte(@Param("nCompte") String nCompte);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT c FROM Compte c WHERE c.nCompte = :nCompte")
    Optional<Compte> findByNCompteForUpdate(@Param("nCompte") String nCompte);
}