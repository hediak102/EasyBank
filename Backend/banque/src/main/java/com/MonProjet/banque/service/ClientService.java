package com.MonProjet.banque.service;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.dto.RegisterRequest;
import com.MonProjet.banque.dto.UserResponse;
import com.MonProjet.banque.exceptions.DuplicateRessourceException;

@Service
public class ClientService {

    private final ClientRepository clientRepository;
    private final PasswordEncoder passwordEncoder;

    public ClientService(ClientRepository clientRepository, PasswordEncoder passwordEncoder) {
        this.clientRepository = clientRepository;
        this.passwordEncoder = passwordEncoder;
    }

    public UserResponse registerClient(RegisterRequest request) {
        if (clientRepository.existsByEmail(request.getEmail())) {
            throw new DuplicateRessourceException("Un compte avec cet email existe déjà.");
        }

        if (clientRepository.existsByCin(request.getCin())) {
            throw new DuplicateRessourceException("Un compte avec ce CIN existe déjà.");
        }

        Client client = new Client();
        client.setNom(request.getNom());
        client.setPrenom(request.getPrenom());
        client.setEmail(request.getEmail());
        client.setMotDePasse(passwordEncoder.encode(request.getMotDePasse()));
        client.setTelephone(request.getTelephone());
        client.setCin(request.getCin());
        client.setDateNaissance(request.getDateNaissance());
        client.setAdresse(request.getAdresse());
        client.setAdmin(false);

        Client savedClient = clientRepository.save(client);

        return UserResponse.builder()
                .id(savedClient.getId())
                .nom(savedClient.getNom())
                .prenom(savedClient.getPrenom())
                .email(savedClient.getEmail())
                .telephone(savedClient.getTelephone())
                .cin(savedClient.getCin())
                .adresse(savedClient.getAdresse())
                .dateCreation(savedClient.getDateCreation())
                .isAdmin(savedClient.isAdmin())
                .build();
    }
}
