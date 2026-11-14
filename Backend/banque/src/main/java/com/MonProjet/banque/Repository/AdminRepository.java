package com.MonProjet.banque.Repository;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.MonProjet.banque.Entity.Admin;

@Repository
public interface AdminRepository extends JpaRepository<Admin, Long> {
    Optional<Admin> findByMatricule(String matricule);

    Optional<Admin> findByEmail(String email);

    boolean existsByEmail(String email);

    boolean existsByCin(String cin);
}
