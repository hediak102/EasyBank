package com.MonProjet.banque.service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.Compte;
import com.MonProjet.banque.Entity.DemandeCompte;
import com.MonProjet.banque.Entity.StatutDemande;
import com.MonProjet.banque.Entity.TypeCompte;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.Repository.CompteRepository;
import com.MonProjet.banque.Repository.DemandeCompteRepository;
import com.MonProjet.banque.dto.AdminDemandeCompteResponse;
import com.MonProjet.banque.dto.DemandeCompteResponse;
import com.MonProjet.banque.exceptions.DuplicateRessourceException;
import com.MonProjet.banque.exceptions.RessourceIntrouvableException;

@Service
public class DemandeCompteService {
    private final ClientRepository clientRepository;
    private final DemandeCompteRepository demandeRepository;
    private final CompteRepository compteRepository;
    private final NotificationService notificationService;
    private final Path storageDirectory;

    public DemandeCompteService(
            ClientRepository clientRepository,
            DemandeCompteRepository demandeRepository,
            CompteRepository compteRepository,
            NotificationService notificationService,
            @Value("${app.private-storage-dir:./private-storage/cin}") String storageDirectory) {
        this.clientRepository = clientRepository;
        this.demandeRepository = demandeRepository;
        this.compteRepository = compteRepository;
        this.notificationService = notificationService;
        this.storageDirectory = Paths.get(storageDirectory).toAbsolutePath().normalize();
    }

    @Transactional(readOnly = true)
    public List<AdminDemandeCompteResponse> listerDemandes() {
        return demandeRepository.findAllByOrderByDateCreationDesc().stream()
                .map(AdminDemandeCompteResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<DemandeCompteResponse> listerMesDemandes(String clientEmail) {
        Client client = clientRepository.findByEmail(clientEmail)
                .orElseThrow(() -> new RessourceIntrouvableException("Client introuvable."));

        return demandeRepository.findByClientOrderByDateCreationDesc(client).stream()
                .map(demande -> DemandeCompteResponse.builder()
                        .id(demande.getId())
                        .typeCompte(demande.getTypeCompte())
                        .statut(demande.getStatut())
                        .dateCreation(demande.getDateCreation())
                        .build())
                .toList();
    }

    @Transactional(readOnly = true)
    public byte[] lireDocument(Long id) {
        DemandeCompte demande = trouverDemande(id);
        Path document = storageDirectory.resolve(demande.getCinDocument()).normalize();
        if (!document.getParent().equals(storageDirectory)) {
            throw new IllegalStateException("Chemin de document invalide.");
        }
        try {
            return Files.readAllBytes(document);
        } catch (IOException ex) {
            throw new RessourceIntrouvableException("Document de la demande introuvable.");
        }
    }

    @Transactional
    public AdminDemandeCompteResponse approuver(Long id) {
        DemandeCompte demande = trouverDemande(id);
        verifierDemandeEnAttente(demande);

        Compte compte = new Compte();
        compte.setClient(demande.getClient());
        compte.setTypeCompte(demande.getTypeCompte());
        compteRepository.save(compte);

        demande.setStatut(StatutDemande.VALIDEE);
        DemandeCompte demandeEnregistree = demandeRepository.save(demande);
        notificationService.creerNotification(
                demande.getClient(),
                demande.getId(),
                "DEMANDE_VALIDEE",
                "Demande de compte approuvée",
                "Votre demande d'ouverture de compte " + demande.getTypeCompte()
                        + " a été validée. Votre compte est désormais actif.");
        return AdminDemandeCompteResponse.from(demandeEnregistree);
    }

    @Transactional
    public AdminDemandeCompteResponse refuser(Long id) {
        DemandeCompte demande = trouverDemande(id);
        verifierDemandeEnAttente(demande);
        demande.setStatut(StatutDemande.REFUSEE);
        DemandeCompte demandeEnregistree = demandeRepository.save(demande);
        notificationService.creerNotification(
                demande.getClient(),
                demande.getId(),
                "DEMANDE_REFUSEE",
                "Demande de compte refusée",
                "Votre demande d'ouverture de compte " + demande.getTypeCompte()
                        + " a été refusée. Veuillez contacter votre agence "
                        + "pour plus d'informations.");
        return AdminDemandeCompteResponse.from(demandeEnregistree);
    }

    private DemandeCompte trouverDemande(Long id) {
        return demandeRepository.findById(id)
                .orElseThrow(() -> new RessourceIntrouvableException("Demande introuvable."));
    }

    private void verifierDemandeEnAttente(DemandeCompte demande) {
        if (demande.getStatut() != StatutDemande.EN_ATTENTE) {
            throw new IllegalArgumentException("Cette demande a déjà été examinée.");
        }
    }

    @Transactional
    public DemandeCompteResponse create(
            TypeCompte typeCompte, MultipartFile cinDocument, Authentication authentication) {
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new IllegalArgumentException("Vous devez être authentifié pour envoyer une demande.");
        }
        if (typeCompte == null) {
            throw new IllegalArgumentException("Le type de compte est obligatoire.");
        }
        validateFile(cinDocument);

        Client client = clientRepository.findByEmail(authentication.getName())
                .orElseThrow(() -> new IllegalArgumentException("Client authentifié introuvable."));

        if (demandeRepository.existsByClientCinAndTypeCompteAndStatut(
                client.getCin(), typeCompte, StatutDemande.EN_ATTENTE)) {
            throw new DuplicateRessourceException(
                    "Une demande de compte de ce type est déjà en attente.");
        }

        try {
            Files.createDirectories(storageDirectory);
            String extension = isPng(cinDocument) ? ".png" : ".jpg";
            String filename = UUID.randomUUID() + extension;
            Path target = storageDirectory.resolve(filename).normalize();
            if (!target.getParent().equals(storageDirectory)) {
                throw new IOException("Chemin de document invalide.");
            }
            cinDocument.transferTo(target);

            DemandeCompte demande = new DemandeCompte();
            demande.setClient(client);
            demande.setTypeCompte(typeCompte);
            demande.setCinDocument(filename);
            DemandeCompte saved = demandeRepository.save(demande);
            return DemandeCompteResponse.builder()
                    .id(saved.getId())
                    .typeCompte(saved.getTypeCompte())
                    .statut(saved.getStatut())
                    .dateCreation(saved.getDateCreation())
                    .build();
        } catch (IOException ex) {
            throw new IllegalStateException("Impossible de sauvegarder le document CIN.", ex);
        }
    }

    private void validateFile(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new IllegalArgumentException("La photo de la CIN est obligatoire.");
        }
        if (file.getSize() > 5 * 1024 * 1024) {
            throw new IllegalArgumentException("La photo de la CIN ne doit pas dépasser 5 Mo.");
        }
        byte[] bytes;
        try {
            bytes = file.getBytes();
        } catch (IOException ex) {
            throw new IllegalArgumentException("La photo de la CIN est illisible.");
        }
        boolean jpeg = bytes.length >= 3
                && (bytes[0] & 0xff) == 0xff
                && (bytes[1] & 0xff) == 0xd8
                && (bytes[2] & 0xff) == 0xff;
        boolean png = bytes.length >= 8
                && (bytes[0] & 0xff) == 0x89
                && (bytes[1] & 0xff) == 0x50
                && (bytes[2] & 0xff) == 0x4e
                && (bytes[3] & 0xff) == 0x47
                && (bytes[4] & 0xff) == 0x0d
                && (bytes[5] & 0xff) == 0x0a
                && (bytes[6] & 0xff) == 0x1a
                && (bytes[7] & 0xff) == 0x0a;
        if (!jpeg && !png) {
            throw new IllegalArgumentException("La photo de la CIN doit être au format JPG ou PNG.");
        }
    }

    private boolean isPng(MultipartFile file) {
        try {
            byte[] bytes = file.getBytes();
            return bytes.length >= 8
                    && (bytes[0] & 0xff) == 0x89
                    && (bytes[1] & 0xff) == 0x50
                    && (bytes[2] & 0xff) == 0x4e
                    && (bytes[3] & 0xff) == 0x47
                    && (bytes[4] & 0xff) == 0x0d
                    && (bytes[5] & 0xff) == 0x0a
                    && (bytes[6] & 0xff) == 0x1a
                    && (bytes[7] & 0xff) == 0x0a;
        } catch (IOException ex) {
            throw new IllegalArgumentException("La photo de la CIN est illisible.");
        }
    }
}
