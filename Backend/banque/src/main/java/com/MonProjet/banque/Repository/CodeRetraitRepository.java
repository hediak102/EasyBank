package com.MonProjet.banque.Repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.stereotype.Repository;

import com.MonProjet.banque.Entity.CodeRetrait;
import com.MonProjet.banque.Entity.StatutTransaction;
import jakarta.persistence.LockModeType;

@Repository
public interface CodeRetraitRepository extends JpaRepository<CodeRetrait, Long> {
    Optional<CodeRetrait> findByCodeHash(String codeHash);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT code FROM CodeRetrait code WHERE code.codeHash = :codeHash")
    Optional<CodeRetrait> findByCodeHashForUpdate(@Param("codeHash") String codeHash);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("""
            SELECT code FROM CodeRetrait code
            WHERE code.dateExpiration <= :now
              AND code.dateUtilisation IS NULL
              AND code.transaction.statut = :status
            """)
    List<CodeRetrait> findExpiredPendingCodes(
            @Param("now") LocalDateTime now,
            @Param("status") StatutTransaction status);
}
