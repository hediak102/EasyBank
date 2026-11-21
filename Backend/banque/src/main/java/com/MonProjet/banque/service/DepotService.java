package com.MonProjet.banque.service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Objects;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.Compte;
import com.MonProjet.banque.Entity.StatutTransaction;
import com.MonProjet.banque.Entity.Transaction;
import com.MonProjet.banque.Entity.TypeTransaction;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.Repository.CompteRepository;
import com.MonProjet.banque.Repository.TransactionRepository;
import com.MonProjet.banque.dto.CompteResponse;
import com.MonProjet.banque.dto.DepotResponse;
import com.MonProjet.banque.dto.OperationHistoriqueResponse;
import com.MonProjet.banque.dto.TransfertRequest;
import com.MonProjet.banque.dto.TransfertResponse;
import com.MonProjet.banque.exceptions.AccesInterditException;
import com.MonProjet.banque.exceptions.RessourceIntrouvableException;

@Service
public class DepotService {
    private static final BigDecimal MONTANT_MAXIMAL = new BigDecimal("10000.00");

    private final ClientRepository clientRepository;
    private final CompteRepository compteRepository;
    private final TransactionRepository transactionRepository;

    public DepotService(
            ClientRepository clientRepository,
            CompteRepository compteRepository,
            TransactionRepository transactionRepository) {
        this.clientRepository = clientRepository;
        this.compteRepository = compteRepository;
        this.transactionRepository = transactionRepository;
    }

    @Transactional
    public DepotResponse deposer(String clientEmail, String nCompte, BigDecimal montant) {
        validerMontant(montant);
        Client client = trouverClient(clientEmail);
        Compte compte = compteRepository.findByNCompte(nCompte)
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

    @Transactional(readOnly = true)
    public List<CompteResponse> listerComptes(String clientEmail) {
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

        if (destination.getClient() != null
                && Objects.equals(destination.getClient().getCin(), client.getCin())) {
            throw new IllegalArgumentException(
                    "Vous ne pouvez pas envoyer de l’argent à votre propre compte.");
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
}
