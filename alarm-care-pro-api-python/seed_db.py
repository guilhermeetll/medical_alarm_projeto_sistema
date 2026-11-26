import os
import sys
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from app.database import Base
from app.models import User, Patient, Device, AlarmConfiguration, AuditLog, VitalSignLog
from app.auth import get_password_hash
from app import crud, schemas

DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://admin:admin@localhost:5432/alarm_app")
engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def seed_data(reset: bool = True):
    Base.metadata.create_all(bind=engine)
    with engine.begin() as conn:
        conn.execute(text("ALTER TABLE users ADD COLUMN IF NOT EXISTS role VARCHAR DEFAULT 'MEDICO' NOT NULL"))
        conn.execute(text("ALTER TABLE patients ADD COLUMN IF NOT EXISTS clinical_profile VARCHAR DEFAULT 'ADULTO' NOT NULL"))
        conn.execute(text("ALTER TABLE alarm_configurations ADD COLUMN IF NOT EXISTS priority VARCHAR DEFAULT 'HIGH' NOT NULL"))
        conn.execute(text("ALTER TABLE alarm_configurations ADD COLUMN IF NOT EXISTS delay_seconds INTEGER DEFAULT 0 NOT NULL"))
        conn.execute(text("ALTER TABLE audit_logs ADD COLUMN IF NOT EXISTS patient_id INTEGER REFERENCES patients(id)"))
        conn.execute(text("ALTER TABLE vital_sign_logs ADD COLUMN IF NOT EXISTS acknowledged_by_user_id INTEGER REFERENCES users(id)"))
        conn.execute(text("ALTER TABLE vital_sign_logs ADD COLUMN IF NOT EXISTS acknowledged_at TIMESTAMPTZ"))
        if reset:
            # Limpa registros de testes anteriores para manter apenas 1 exemplo limpo por ator/perfil/equipamento
            conn.execute(
                text(
                    "TRUNCATE TABLE vital_sign_logs, audit_logs, alarm_configurations, devices, patients, users RESTART IDENTITY CASCADE"
                )
            )

    db = SessionLocal()
    if not reset and db.query(User).count() > 0:
        db.close()
        return

    # 1. Exatamente 1 Usuário para cada Ator do Sistema (4 atores RBAC)
    users_seed = [
        ("admin", "admin@hucam.edu.br", "Administrador UTI", "ADMIN", True, "admin"),
        ("medico", "medico@hucam.edu.br", "Dr. Carlos Mendes (Médico Intensivista)", "MEDICO", False, "admin123"),
        ("enfermeiro", "enfermeiro@hucam.edu.br", "Enf. Ana Paula Costa (Enfermeira UTI)", "ENFERMEIRO", False, "admin123"),
        ("eng_clinico", "engenharia@hucam.edu.br", "Eng. Roberto Almeida (Engenheiro Clínico)", "ENGENHEIRO_CLINICO", False, "admin123"),
    ]
    created_users = {}
    for username, email, full_name, role, is_super, raw_pwd in users_seed:
        u = User(
            username=username,
            email=email,
            full_name=full_name,
            role=role,
            hashed_password=get_password_hash(raw_pwd),
            is_active=True,
            is_superuser=is_super,
        )
        db.add(u)
        db.commit()
        db.refresh(u)
        created_users[username] = u
        print(f"[Ator] Usuário '{username}' ({role}) criado com ID {u.id}")

    # 2. Exatamente 1 Paciente para cada Perfil Fisiológico (4 perfis clínicos)
    patients_seed = [
        ("João da Silva", "PRONT-001", "Leito 01", "ADULTO"),
        ("Maria Souza", "PRONT-002", "Leito 02", "IDOSO"),
        ("Pedro Henrique (RN)", "PRONT-003", "Leito 03 - Neonatal", "NEONATO"),
        ("Antônio Ferreira", "PRONT-004", "Leito 04", "CRONICO"),
    ]
    created_patients = {}
    for name, mr, bed, profile in patients_seed:
        p = Patient(name=name, medical_record=mr, bed=bed, clinical_profile=profile, is_active=True)
        db.add(p)
        db.commit()
        db.refresh(p)
        created_patients[profile] = p
        print(f"[Paciente] '{name}' (Perfil: {profile}, {bed}) criado com ID {p.id}")

    # 3. Equipamentos Médico-Assistenciais padronizados (1 por simulador ativo)
    devices_seed = [
        ("Monitor Multiparamétrico Leito 01", "monitor", "MONITOR001"),
        ("Monitor Multiparamétrico Leito 02", "monitor", "MONITOR002"),
        ("Ventilador Mecânico Pulmonar Leito 01", "ventilator", "VENTILATOR001"),
        ("Bomba de Infusão Leito 01", "bomb", "BOMB001"),
    ]
    created_devices = {}
    for name, dtype, sn in devices_seed:
        d = Device(name=name, type=dtype, serial_number=sn)
        db.add(d)
        db.commit()
        db.refresh(d)
        created_devices[sn] = d
        print(f"[Dispositivo] '{name}' ({dtype} - S/N: {sn}) criado com ID {d.id}")

    # 4. Configuração Clínica Inicial de Exemplo (criada pelo Médico Intensivista)
    medico_user = created_users["medico"]
    p_adulto = created_patients["ADULTO"]
    p_idoso = created_patients["IDOSO"]

    crud.create_alarm_configuration(
        db=db,
        config=schemas.AlarmConfigurationCreate(
            patient_id=p_adulto.id,
            device_id=created_devices["MONITOR001"].id,
            parameter_name="heart_rate",
            min_value=60.0,
            max_value=100.0,
            priority="HIGH",
            delay_seconds=5,
            notification_type="Notificação Sonora",
            is_active=True,
            justification="Parametrização inicial de admissão para perfil Adulto (Leito 01)",
        ),
        user_id=medico_user.id,
    )

    crud.create_alarm_configuration(
        db=db,
        config=schemas.AlarmConfigurationCreate(
            patient_id=p_idoso.id,
            device_id=created_devices["MONITOR002"].id,
            parameter_name="spo2",
            min_value=90.0,
            max_value=100.0,
            priority="MEDIUM",
            delay_seconds=5,
            notification_type="Notificação Visual",
            is_active=True,
            justification="Parametrização inicial de SpO2 para paciente Idoso (Leito 02)",
        ),
        user_id=medico_user.id,
    )

    db.close()
    print("Banco de dados limpo e populado com exatamente 1 modelo por ator/perfil/equipamento!")


if __name__ == "__main__":
    seed_data()
