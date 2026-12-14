package bti.pds.dinner.sales.domain;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public class PharmaSaleConsumptionStrategy implements SaleConsumptionStrategy {

    private final double productionLossFactor;

    public PharmaSaleConsumptionStrategy() {
        this(0.05);
    }

    @Autowired
    public PharmaSaleConsumptionStrategy(
            @Value("${app.pharma.sales.production-loss-factor:0.05}") double productionLossFactor
    ) {
        if (!Double.isFinite(productionLossFactor) || productionLossFactor < 0.0) {
            throw new IllegalArgumentException("Production loss factor must be finite and not negative");
        }
        this.productionLossFactor = productionLossFactor;
    }

    @Override
    public boolean canBeCancelled(SaleStatus saleStatus) {
        return saleStatus == SaleStatus.PENDENTE;
    }

    @Override
    public boolean shouldRestoreOnCancellation(SaleStatus saleStatus) {
        return saleStatus == SaleStatus.PENDENTE;
    }

    @Override
    public double getProductionLossFactor() {
        return productionLossFactor;
    }
}
