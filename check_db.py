import requests
import json

BASE_URL = "http://localhost:8000"

def get_data():
    try:
        # Pega Pacientes
        patients = requests.get(f"{BASE_URL}/patients/").json()
        print("\n=== PACIENTES ===")
        for p in patients:
            print(f"ID: {p['id']} - Nome: {p['name']}")
            
        # Pega Dispositivos
        devices = requests.get(f"{BASE_URL}/devices/").json()
        print("\n=== DISPOSITIVOS ===")
        for d in devices:
            print(f"ID: {d['id']} - Serial: {d['serial_number']}")
            
        # Pega Configurações
        configs = requests.get(f"{BASE_URL}/configs/").json()
        print("\n=== CONFIGURAÇÕES ATUAIS ===")
        for c in configs:
            p_id = c['patient_id']
            p_name = next((p['name'] for p in patients if p['id'] == p_id), "Desconhecido")
            d_sn = c['device']['serial_number'] if c['device'] else "Sem Device"
            print(f"Paciente: {p_name} | Device: {d_sn} | Parâmetro: {c['parameter_name']}")
            
    except Exception as e:
        print(f"Erro: {e}")

if __name__ == "__main__":
    get_data()
