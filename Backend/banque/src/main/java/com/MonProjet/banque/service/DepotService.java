package com.MonProjet.banque.service;

import java.math.BigDecimal;
<<<<<<< HEAD
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.HexFormat;
=======
import java.time.LocalDate;
import java.time.LocalDateTime;
>>>>>>> 5a302a3d962cfcb3a14284aec44841057a027654
import java.util.List;
import java.util.Objects;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.scheduling.annotation.Scheduled;

import com.MonProjet.banque.Entity.CodeRetrait;
import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.Compte;
import com.MonProjet.banque.Entity.StatutTransaction;
import com.MonProjet.banque.Entity.Transaction;
import com.MonProjet.banque.Entity.TypeTransaction;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.Repository.CodeRetraitRepository;
import com.MonProjet.banque.Repository.CompteRepository;
import com.MonProjet.banque.Repository.TransactionRepository;
import com.MonProjet.banque.dto.CompteResponse;
import com.MonProjet.banque.dto.DepotResponse;
<<<<<<< HEAD
import com.MonProjet.banque.dto.RetraitResponse;
=======
import com.MonProjet.banque.dto.OperationHistoriqueResponse;
>>>>>>> 5a302a3d962cfcb3a14284aec44841057a027654
import com.MonProjet.banque.dto.TransfertRequest;
import com.MonProjet.banque.dto.TransfertResponse;
import com.MonProjet.banque.dto.ValidationRetraitResponse;
import com.MonProjet.banque.exceptions.AccesInterditException;
import com.MonProjet.banque.exceptions.RessourceIntrouvableException;

@Service
public class DepotService {
    private static final BigDecimal MONTANT_MAXIMAL = new BigDecimal("10000.00");
    private static final int DUREE_VALIDITE_CODE_MINUTES = 15;
    private static final SecureRandom SECURE_RANDOM = new SecureRandom();

    private final ClientRepository clientRepository;
    private final CompteRepository compteRepository;
    private final TransactionRepository transactionRepository;
    private final CodeRetraitRepository codeRetraitRepository;

    public DepotService(
            ClientRepository clientRepository,
            CompteRepository compteRepository,
            TransactionRepository transactionRepository,
            CodeRetraitRepository codeRetraitRepository) {
        this.clientRepository = clientRepository;
        this.compteRepository = compteRepository;
        this.transactionRepository = transactionRepository;
        this.codeRetraitRepository = codeRetraitRepository;
    }

    @Transactional
    public DepotResponse deposer(String clientEmail, String nCompte, BigDecimal montant) {
        libererCodesExpires();
        validerMontant(montant);
        Client client = trouverClient(clientEmail);
        Compte compte = compteRepository.findByNCompteForUpdate(nCompte)
                .orElseThrow(() -> new RessourceIntrouvableException("Compte introuvable."));

        if (compte.getClient() == null
                || !Objects.equals(compte.getClient().getCin(), client.getCin())) {
            throw new AccesInterditException("Ce compte n'appartient pas au client authentifié.");
        }

        BigDecimal nouveauSolde = compte.getSolde().add(montant);
        compte.setSolde(nouveauSolde);
        Compte compteEnregistre = compteRepository.save(compte);

        Transaction transaction = new Transaction();
        transaction.setType(TypeTransaction.DEPOT);
        transaction.setMontant(montant);
        transaction.setMotif("Dépôt");
        transaction.setStatut(StatutTransaction.VALIDEE);
        transaction.setCompteSource(null);
        transaction.setCompteDestination(compteEnregistre);
        Transaction transactionEnregistree = transactionRepository.save(transaction);

        return new DepotResponse(
                transactionEnregistree.getReference(),
                transactionEnregistree.getType(),
                transactionEnregistree.getMontant(),
                compteEnregistre.getSolde(),
                transactionEnregistree.getDate(),
                transactionEnregistree.getStatut());
    }

    @Transactional
    public RetraitResponse retirer(String clientEmail, String nCompte, BigDecimal montant) {
        libererCodesExpires();
        validerMontant(montant);
        Client client = trouverClient(clientEmail);
        Compte compte = compteRepository.findByNCompteForUpdate(nCompte)
                .orElseThrow(() -> new RessourceIntrouvableException("Compte introuvable."));

        if (compte.getClient() == null
                || !Objects.equals(compte.getClient().getCin(), client.getCin())) {
            throw new AccesInterditException("Ce compte n'appartient pas au client authentifié.");
        }

        if (compte.getSolde().compareTo(montant) < 0) {
            throw new IllegalArgumentException("Solde insuffisant pour effectuer le retrait.");
        }

        compte.setSolde(compte.getSolde().subtract(montant));
        Compte compteEnregistre = compteRepository.save(compte);

        Transaction transaction = new Transaction();
        transaction.setType(TypeTransaction.RETRAIT);
        transaction.setMontant(montant);
        transaction.setStatut(StatutTransaction.EN_ATTENTE);
        transaction.setCompteSource(compteEnregistre);
        transaction.setCompteDestination(null);
        Transaction transactionEnregistree = transactionRepository.save(transaction);
        LocalDateTime expirationCode = LocalDateTime.now().plusMinutes(
                DUREE_VALIDITE_CODE_MINUTES);
        String code = genererCodeRetrait();

        CodeRetrait codeRetrait = new CodeRetrait();
        codeRetrait.setCodeHash(hasherCode(code));
        codeRetrait.setDateExpiration(expirationCode);
        codeRetrait.setTransaction(transactionEnregistree);
        codeRetraitRepository.save(codeRetrait);

        return new RetraitResponse(
                transactionEnregistree.getReference(),
                transactionEnregistree.getType(),
                transactionEnregistree.getMontant(),
                compteEnregistre.getSolde(),
                transactionEnregistree.getDate(),
                transactionEnregistree.getStatut(),
                code,
                expirationCode);
    }

    @Transactional
    public ValidationRetraitResponse validerCodeRetrait(String code) {
        LocalDateTime maintenant = LocalDateTime.now();
        libererCodesExpires(maintenant);
        CodeRetrait codeRetrait = codeRetraitRepository
                .findByCodeHashForUpdate(hasherCode(code))
                .orElse(null);
        if (codeRetrait == null) {
            return new ValidationRetraitResponse(
                    false, "Code invalide ou déjà utilisé.", null, null);
        }

        Transaction transaction = codeRetrait.getTransaction();
        if (codeRetrait.getDateExpiration().compareTo(maintenant) <= 0
                || transaction.getStatut() == StatutTransaction.REJETEE) {
            return new ValidationRetraitResponse(
                    false, "Code expiré.", transaction.getReference(), transaction.getMontant());
        }
        if (codeRetrait.getDateUtilisation() != null
                || transaction.getStatut() != StatutTransaction.EN_ATTENTE) {
            return new ValidationRetraitResponse(
                    false, "Code invalide ou déjà utilisé.", null, null);
        }

        codeRetrait.setDateUtilisation(maintenant);
        transaction.setStatut(StatutTransaction.VALIDEE);
        codeRetraitRepository.save(codeRetrait);
        transactionRepository.save(transaction);
        return new ValidationRetraitResponse(
                true, "Retrait autorisé. Le distributeur peut remettre les espèces.",
                transaction.getReference(), transaction.getMontant());
    }

    @Scheduled(fixedRate = 60_000)
    @Transactional
    public void libererCodesExpiresPeriodiquement() {
        libererCodesExpires(LocalDateTime.now());
    }

    @Transactional
    public List<CompteResponse> listerComptes(String clientEmail) {
        libererCodesExpires();
        Client client = trouverClient(clientEmail);
        return compteRepository.findByClient(client).stream()
                .map(compte -> new CompteResponse(
                        compte.getNCompte(), compte.getTypeCompte(), compte.getSolde()))
                .toList();
    }

    @Transactional(readOnly = true)
    public void verifierCompteDestination(String nCompteDestination) {
        compteRepository.findByNCompte(nCompteDestination)
                .orElseThrow(() -> new RessourceIntrouvableException(
                        "Compte destinataire introuvable."));
    }

    @Transactional(readOnly = true)
    public void verifierCompteExterne(String clientEmail, String nCompteDestination) {
        Client client = trouverClient(clientEmail);
        Compte destination = compteRepository.findByNCompte(nCompteDestination)
                .orElseThrow(() -> new RessourceIntrouvableException(
                        "Compte destinataire introuvable."));
        if (destination.getClient() != null
                && Objects.equals(destination.getClient().getCin(), client.getCin())) {
            throw new IllegalArgumentException(
                    "Vous ne pouvez pas envoyer de l’argent à votre propre compte.");
        }
    }

    @Transactional(readOnly = true)
    public List<OperationHistoriqueResponse> historique(
            String clientEmail,
            String nCompte,
            com.MonProjet.banque.Entity.TypeTransaction type,
            LocalDate dateDebut,
            LocalDate dateFin) {
        Client client = trouverClient(clientEmail);
        LocalDateTime debut = dateDebut == null ? null : dateDebut.atStartOfDay();
        LocalDateTime fin = dateFin == null ? null : dateFin.plusDays(1).atStartOfDay();

        return transactionRepository.rechercherHistoriqueClient(
                        client.getCin(), nCompte, type, debut, fin)
                .stream()
                .map(transaction -> new OperationHistoriqueResponse(
                        transaction.getReference(),
                        transaction.getType(),
                        transaction.getMontant(),
                        transaction.getMotif(),
                        transaction.getDate(),
                        transaction.getStatut(),
                        transaction.getCompteSource() == null
                                ? null
                                : transaction.getCompteSource().getNCompte(),
                        transaction.getCompteDestination() == null
                                ? null
                                : transaction.getCompteDestination().getNCompte()))
                .toList();
    }

    @Transactional
    public TransfertResponse transferer(
            String clientEmail, String nCompteSource, TransfertRequest request) {
        libererCodesExpires();
        validerMontant(request.getMontant());
        Client client = trouverClient(clientEmail);
        Compte source = compteRepository.findByNCompte(nCompteSource)
                .orElseThrow(() -> new RessourceIntrouvableException("Compte source introuvable."));

        if (source.getClient() == null
                || !Objects.equals(source.getClient().getCin(), client.getCin())) {
            throw new AccesInterditException("Le compte source n'appartient pas au client authentifié.");
        }

        if (nCompteSource.equals(request.getNCompteDestination())) {
            throw new IllegalArgumentException("Le compte destinataire doit être différent du compte source.");
        }

        Compte destination = compteRepository.findByNCompte(request.getNCompteDestination())
                .orElseThrow(() -> new RessourceIntrouvableException("Compte destinataire introuvable."));

<<<<<<< HEAD
        if (nCompteSource.compareTo(destination.getNCompte()) < 0) {
            source = compteRepository.findByNCompteForUpdate(nCompteSource)
                    .orElseThrow(() -> new RessourceIntrouvableException("Compte source introuvable."));
            destination = compteRepository.findByNCompteForUpdate(destination.getNCompte())
                    .orElseThrow(() -> new RessourceIntrouvableException("Compte destinataire introuvable."));
        } else {
            destination = compteRepository.findByNCompteForUpdate(destination.getNCompte())
                    .orElseThrow(() -> new RessourceIntrouvableException("Compte destinataire introuvable."));
            source = compteRepository.findByNCompteForUpdate(nCompteSource)
                    .orElseThrow(() -> new RessourceIntrouvableException("Compte source introuvable."));
=======
        if (destination.getClient() != null
                && Objects.equals(destination.getClient().getCin(), client.getCin())) {
            throw new IllegalArgumentException(
                    "Vous ne pouvez pas envoyer de l’argent à votre propre compte.");
>>>>>>> 5a302a3d962cfcb3a14284aec44841057a027654
        }

        if (source.getSolde().compareTo(request.getMontant()) < 0) {
            throw new IllegalArgumentException("Solde insuffisant pour effectuer le transfert.");
        }

        source.setSolde(source.getSolde().subtract(request.getMontant()));
        destination.setSolde(destination.getSolde().add(request.getMontant()));
        Compte sourceEnregistre = compteRepository.save(source);
        compteRepository.save(destination);

        Transaction transaction = new Transaction();
        transaction.setType(TypeTransaction.TRANSFERT);
        transaction.setMontant(request.getMontant());
        transaction.setMotif(request.getMotif() == null ? "" : request.getMotif().trim());
        transaction.setStatut(StatutTransaction.VALIDEE);
        transaction.setCompteSource(sourceEnregistre);
        transaction.setCompteDestination(destination);
        Transaction transactionEnregistree = transactionRepository.save(transaction);

        return new TransfertResponse(
                transactionEnregistree.getReference(),
                transactionEnregistree.getType(),
                transactionEnregistree.getMontant(),
                transactionEnregistree.getMotif(),
                sourceEnregistre.getSolde(),
                destination.getNCompte(),
                transactionEnregistree.getDate(),
                transactionEnregistree.getStatut());
    }

    private Client trouverClient(String clientEmail) {
        return clientRepository.findByEmail(clientEmail)
                .orElseThrow(() -> new AccesInterditException(
                        "Accès réservé au client authentifié."));
    }

    private void validerMontant(BigDecimal montant) {
        if (montant == null) {
            throw new IllegalArgumentException("Le montant est obligatoire.");
        }
        if (montant.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Le montant doit être supérieur à zéro.");
        }
        if (montant.scale() > 2) {
            throw new IllegalArgumentException(
                    "Le montant doit comporter au maximum deux décimales.");
        }
        if (montant.compareTo(MONTANT_MAXIMAL) > 0) {
            throw new IllegalArgumentException("Le montant ne doit pas dépasser 10000.");
        }
    }

    private void libererCodesExpires() {
        libererCodesExpires(LocalDateTime.now());
    }

    private void libererCodesExpires(LocalDateTime maintenant) {
        List<CodeRetrait> codesExpires = codeRetraitRepository.findExpiredPendingCodes(
                maintenant, StatutTransaction.EN_ATTENTE);
        for (CodeRetrait code : codesExpires) {
            Transaction transaction = code.getTransaction();
            Compte compte = compteRepository.findByNCompteForUpdate(
                    transaction.getCompteSource().getNCompte())
                    .orElseThrow(() -> new RessourceIntrouvableException("Compte introuvable."));
            compte.setSolde(compte.getSolde().add(transaction.getMontant()));
            compteRepository.save(compte);
            transaction.setStatut(StatutTransaction.REJETEE);
            transactionRepository.save(transaction);
        }
    }

    private String genererCodeRetrait() {
        return Integer.toString(SECURE_RANDOM.nextInt(10_000_000, 100_000_000));
    }

    private String hasherCode(String code) {
        try {
            byte[] hash = MessageDigest.getInstance("SHA-256")
                    .digest(code.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 is not available.", exception);
        }
    }
}
