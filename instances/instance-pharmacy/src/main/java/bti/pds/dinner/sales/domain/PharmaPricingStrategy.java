package bti.pds.dinner.sales.domain;

import bti.pds.dinner.sales.domain.exception.OutOfDeliveryAreaException;
import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.util.List;
import java.util.Objects;

@Component
public class PharmaPricingStrategy implements OrderPricingStrategy {

    private final BigDecimal compoundingFeePerItem;
    private final BigDecimal thermalShippingSurcharge;

    public PharmaPricingStrategy() {
        this(new BigDecimal("12.00"), new BigDecimal("8.00"));
    }

    @Autowired
    public PharmaPricingStrategy(
            @Value("${app.pharma.pricing.compounding-fee-per-item:12.00}") BigDecimal compoundingFeePerItem,
            @Value("${app.pharma.pricing.thermal-shipping-surcharge:8.00}") BigDecimal thermalShippingSurcharge
    ) {
        Objects.requireNonNull(compoundingFeePerItem, "Compounding fee per item is required");
        Objects.requireNonNull(thermalShippingSurcharge, "Thermal shipping surcharge is required");
        if (compoundingFeePerItem.signum() < 0 || thermalShippingSurcharge.signum() < 0) {
            throw new IllegalArgumentException("Pricing fees must not be negative");
        }
        this.compoundingFeePerItem = compoundingFeePerItem;
        this.thermalShippingSurcharge = thermalShippingSurcharge;
    }

    @Override
    public BigDecimal calculateOrderTotal(Sale sale, @NonNull List<SaleItem> items, BigDecimal baseDeliveryFee) {
        BigDecimal itemsCost = items.stream()
                .map(SaleItem::getSubtotal)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        BigDecimal technicalCompoundingFee = compoundingFeePerItem
                .multiply(BigDecimal.valueOf(items.size()));

        BigDecimal total = itemsCost.add(technicalCompoundingFee);

        if (baseDeliveryFee != null) {
            total = total.add(baseDeliveryFee);
        }

        return total;
    }

    @Override
    public BigDecimal calculateDeliveryFee(Address address, List<SaleItem> items) {
        if (address.getCity() == null || !address.getCity().trim().equalsIgnoreCase("Natal")) {
            throw new OutOfDeliveryAreaException("Unfortunately, we do not deliver to the city: " + address.getCity());
        }

        String normalizedNeighborhood = address.getNeighborhood() != null
                ? address.getNeighborhood().trim().toLowerCase()
                : "";

        BigDecimal baseNeighborhoodFee = switch (normalizedNeighborhood) {
            case "ponta negra", "capim macio", "neópolis" -> new BigDecimal("5.00");
            case "candelária", "lagoa nova", "nova descoberta", "tirol", "petrópolis" -> new BigDecimal("7.50");
            case "alecrim", "quintas", "bairro das roças", "areia preta", "mãe luiza" -> new BigDecimal("10.00");
            case "zona norte", "potengi", "pajuçara", "redinha", "igapó" -> new BigDecimal("15.00");
            default -> new BigDecimal("10.00");
        };

        return baseNeighborhoodFee.add(thermalShippingSurcharge);
    }
}
