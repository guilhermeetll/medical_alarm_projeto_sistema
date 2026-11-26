import requests
import json

BASE_URL = "http://localhost:8000"

def setup():
    try:
        # 1. Cria um segundo paciente se não existir
        print("Criando/Verificando Paciente B...")
        p_data = {"name": "Paciente B", "hospital_id": "PT-002", "bed_number": "LEITO-02"}
        p_resp = requests.post(f"{BASE_URL}/patients/", json=p_data)
        if p_resp.status_code == 200:
            patient = p_resp.json()
        else:
            # Tenta buscar se já existir
            patients = requests.get(f"{BASE_URL}/patients/").json()
            patient = next((p for p in patients if p['name'] == "Paciente B"), patients[-1])
        
        print(f"Paciente selecionado: {patient['name']} (ID: {patient['id']})")

        # 2. Verifica/Cria o Dispositivo MONITOR002
        print("Criando/Verificando MONITOR002...")
        d_data = {"serial_number": "MONITOR002", "device_type": "monitor", "model": "Prolife Simulation"}
        d_resp = requests.post(f"{BASE_URL}/devices/", json=d_data)
        if d_resp.status_code == 200:
            device = d_resp.json()
        else:
            devices = requests.get(f"{BASE_URL}/devices/").json()
            device = next((d for d in devices if d['serial_number'] == "MONITOR002"), devices[0])
        
        print(f"Dispositivo selecionado: {device['serial_number']} (ID: {device['id']})")

        # 3. Cria a Configuração Clínica para MONITOR002
        print("Atrelando MONITOR002 ao Paciente B...")
        # Primeiro pegamos o token (simulando admin/admin)
        auth_resp = requests.post(f"{BASE_URL}/auth/token", data={"username": "admin", "password": "admin"})
        token = auth_resp.json()["access_token"]
        headers = {"Authorization": f"Bearer {token}"}

        config_data = {
            "patient_id": patient['id'],
            "device_id": device['id'],
            "parameter_name": "heart_rate",
            "min_value": 50.0,
            "max_value": 120.0,
            "is_active": True,
            "justification": "Configuração inicial Monitor 2"
        }
        
        c_resp = requests.post(f"{BASE_URL}/configs/alarm", json=config_data, headers=headers)
        if c_resp.status_code == 200:
            print("✅ Sucesso! MONITOR002 agora está atrelado ao Paciente B.")
        else:
            print(f"❌ Erro ao criar configuração: {c_resp.text}")

    except Exception as e:
        print(f"Erro: {e}")

if __name__ == "__main__":
    setup()
