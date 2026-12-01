package com.MonProjet.banque.Repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.Notification;

@Repository
public interface NotificationRepository extends JpaRepository<Notification, Long> {
    List<Notification> findByClientOrderByDateCreationDesc(Client client);

    long countByClientAndLuFalse(Client client);

    List<Notification> findByClientAndLuFalse(Client client);
}
