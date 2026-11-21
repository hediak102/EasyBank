package com.MonProjet.banque.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.web.SecurityFilterChain;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.Repository.AdminRepository;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public UserDetailsService userDetailsService(
            ClientRepository clientRepository, AdminRepository adminRepository) {
        return username -> {
            var client = clientRepository.findByEmail(username);
            if (client.isPresent()) {
                var value = client.get();
                return org.springframework.security.core.userdetails.User
                        .withUsername(value.getEmail())
                        .password(value.getMotDePasse())
                        .roles(value.isAdmin() ? "ADMIN" : "CLIENT")
                        .build();
            }

            var admin = adminRepository.findByMatricule(username);
            if (admin.isPresent()) {
                return org.springframework.security.core.userdetails.User
                        .withUsername(admin.get().getMatricule())
                        .password(admin.get().getMotDePasse())
                        .roles("ADMIN")
                        .build();
            }

            throw new UsernameNotFoundException("Utilisateur introuvable.");
        };
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
            .csrf(AbstractHttpConfigurer::disable)
            .cors(Customizer.withDefaults())
            .authorizeHttpRequests(auth -> auth
                .requestMatchers("/api/auth/register").permitAll()
                .requestMatchers("/api/admin/**").hasRole("ADMIN")
                .requestMatchers("/api/atm/**").hasRole("ADMIN")
                .anyRequest().authenticated()   
            )
            .httpBasic(Customizer.withDefaults());

        return http.build();
    }
}
