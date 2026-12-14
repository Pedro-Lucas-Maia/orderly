package bti.pds.dinner.sales.domain;

import bti.pds.dinner.sales.domain.exception.OutOfDeliveryAreaException;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.text.Normalizer;
import java.util.List;
import java.util.Locale;
import java.util.Set;

@Component
public class PcBuilderPricingStrategy implements OrderPricingStrategy {

    private static final Set<String> GRANDE_NATAL_CITIES = Set.of(
            "natal",
            "parnamirim",
            "sao goncalo do amarante",
            "macaiba"
    );

    private final BigDecimal assemblyFeePerMachine;
    private final BigDecimal insuranceRate;

    public PcBuilderPricingStrategy() {
        this(new BigDecimal("250.00"), new BigDecimal("0.015"));
    }

    @Autowired
    public PcBuilderPricingStrategy(
            @Value("${app.pcbuilder.pricing.assembly-fee:250.00}") BigDecimal assemblyFeePerMachine,
            @Value("${app.pcbuilder.pricing.insurance-rate:0.015}") BigDecimal insuranceRate
    ) {
        this.assemblyFeePerMachine = assemblyFeePerMachine;
        this.insuranceRate = insuranceRate;
    }

    @Override
    public BigDecimal calculateOrderTotal(Sale sale, List<SaleItem> items, BigDecimal baseDeliveryFee) {
        if (items == null || items.isEmpty()) {
            return BigDecimal.ZERO;
        }

        BigDecimal subtotal = items.stream()
                .map(SaleItem::getSubtotal)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        int totalMachines = items.stream()
                .mapToInt(SaleItem::getQuantity)
                .sum();

        BigDecimal assemblyTotal = assemblyFeePerMachine.multiply(BigDecimal.valueOf(totalMachines));
        BigDecimal insurance = subtotal.multiply(insuranceRate);
        BigDecimal freight = baseDeliveryFee != null ? baseDeliveryFee : BigDecimal.ZERO;

        return subtotal
                .add(assemblyTotal)
                .add(insurance)
                .add(freight)
                .setScale(2, RoundingMode.HALF_UP);
    }

    @Override
    public BigDecimal calculateDeliveryFee(Address address, List<SaleItem> items) {
        if (address == null || address.getCity() == null || address.getCity().isBlank() || address.getZipCode() == null) {
            throw new OutOfDeliveryAreaException("Invalid delivery address");
        }

        String sanitizedZip = address.getZipCode().replaceAll("[-.\\s]", "");
        if (!sanitizedZip.matches("\\d{8}")) {
            throw new OutOfDeliveryAreaException("Invalid ZIP code: " + address.getZipCode());
        }

        String normalizedCity = normalizeCity(address.getCity());
        if (sanitizedZip.startsWith("59") && GRANDE_NATAL_CITIES.contains(normalizedCity)) {
            return new BigDecimal("35.00");
        }

        return switch (sanitizedZip.charAt(0)) {
            case '4', '5' -> new BigDecimal("85.00");
            case '0', '1', '2', '3' -> new BigDecimal("130.00");
            case '6', '7' -> new BigDecimal("160.00");
            case '8', '9' -> new BigDecimal("175.00");
            default -> throw new OutOfDeliveryAreaException("Unsupported ZIP code region: " + address.getZipCode());
        };
    }

    private static String normalizeCity(String city) {
        return Normalizer.normalize(city.trim(), Normalizer.Form.NFD)
                .replaceAll("\\p{M}", "")
                .toLowerCase(Locale.ROOT);
    }
}
