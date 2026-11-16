package com.MonProjet.banque.auth;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Repository.AdminRepository;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.config.SecurityConfig;
import com.MonProjet.banque.controller.AuthController;
import com.MonProjet.banque.service.ClientService;

class AdminRoleAuthenticationTest {
    private static final String EMAIL = "admin@example.com";

    @Test
    void clientMarkedAsAdminReceivesAdminAuthority() {
        ClientRepository clients = mock(ClientRepository.class);
        AdminRepository admins = mock(AdminRepository.class);
        Client adminClient = adminClient(true);
        when(clients.findByEmail(EMAIL)).thenReturn(Optional.of(adminClient));

        var user = new SecurityConfig()
                .userDetailsService(clients, admins)
                .loadUserByUsername(EMAIL);

        assertTrue(user.getAuthorities().contains(
                new SimpleGrantedAuthority("ROLE_ADMIN")));
    }

    @Test
    void authMeReportsAdminForClientMarkedAsAdmin() {
        ClientRepository clients = mock(ClientRepository.class);
        AdminRepository admins = mock(AdminRepository.class);
        when(clients.findByEmail(EMAIL)).thenReturn(Optional.of(adminClient(true)));
        var controller = new AuthController(mock(ClientService.class), clients, admins);
        var authentication = new UsernamePasswordAuthenticationToken(EMAIL, "password");

        var response = controller.me(authentication);

        assertEquals("ADMIN", response.getBody().getRole());
    }

    @Test
    void regularClientKeepsClientAuthority() {
        ClientRepository clients = mock(ClientRepository.class);
        AdminRepository admins = mock(AdminRepository.class);
        when(clients.findByEmail(EMAIL)).thenReturn(Optional.of(adminClient(false)));

        var user = new SecurityConfig()
                .userDetailsService(clients, admins)
                .loadUserByUsername(EMAIL);

        assertEquals(List.of(new SimpleGrantedAuthority("ROLE_CLIENT")),
                List.copyOf(user.getAuthorities()));
    }

    private Client adminClient(boolean isAdmin) {
        Client client = new Client();
        client.setEmail(EMAIL);
        client.setMotDePasse("encoded-password");
        client.setAdmin(isAdmin);
        return client;
    }
}
