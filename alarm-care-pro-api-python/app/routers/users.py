from typing import List
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from ..database import get_db
from ..schemas import User as UserSchema, UserCreate, UserUpdate
from ..models import User, AuditLog
from ..auth import get_current_active_user
from ..crud import (
    get_user, get_users, create_user, update_user, delete_user,
    get_user_by_email, get_user_by_username
)

router = APIRouter(prefix="/users", tags=["users"])


def _is_admin(user: User) -> bool:
    return bool(user.is_superuser or getattr(user, "role", "").upper() == "ADMIN")


@router.post("/", response_model=UserSchema)
def create_new_user(
    user: UserCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_active_user)
):
    if not _is_admin(current_user):
        raise HTTPException(status_code=403, detail="Not enough permissions (UC13-E2)")
    
    db_user = get_user_by_email(db, email=user.email)
    if db_user:
        raise HTTPException(status_code=400, detail="Email already registered")
    
    db_user = get_user_by_username(db, username=user.username)
    if db_user:
        raise HTTPException(status_code=400, detail="Username already taken")
    
    created = create_user(db=db, user=user)
    db.add(AuditLog(
        user_id=current_user.id,
        action="CREATE",
        target_type="user",
        target_id=created.id,
        new_value=f'{{"username": "{created.username}", "role": "{created.role}"}}',
        justification=f"Cadastro administrativo de usuário (UC13) por {current_user.username}",
    ))
    db.commit()
    return created


@router.get("/", response_model=List[UserSchema])
def read_users(
    skip: int = 0,
    limit: int = 100,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_active_user)
):
    if not _is_admin(current_user):
        raise HTTPException(status_code=403, detail="Apenas Administradores podem listar todos os usuários (UC13-E2)")
    users = get_users(db, skip=skip, limit=limit)
    return users


@router.get("/{user_id}", response_model=UserSchema)
def read_user(
    user_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_active_user)
):
    if not _is_admin(current_user) and current_user.id != user_id:
        raise HTTPException(status_code=403, detail="Not enough permissions")
    db_user = get_user(db, user_id=user_id)
    if db_user is None:
        raise HTTPException(status_code=404, detail="User not found")
    return db_user


@router.put("/{user_id}", response_model=UserSchema)
def update_existing_user(
    user_id: int,
    user: UserUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_active_user)
):
    is_adm = _is_admin(current_user)
    if not is_adm and current_user.id != user_id:
        raise HTTPException(status_code=403, detail="Not enough permissions")
    
    # Segurança contra escalação de privilégio (UC13-A1): usuário comum não pode alterar próprio role/is_superuser/is_active
    if not is_adm:
        user.role = None
        user.is_superuser = None
        user.is_active = None
    
    db_user = update_user(db, user_id=user_id, user=user)
    if db_user is None:
        raise HTTPException(status_code=404, detail="User not found")
    db.add(AuditLog(
        user_id=current_user.id,
        action="UPDATE",
        target_type="user",
        target_id=db_user.id,
        new_value=f'{{"username": "{db_user.username}", "role": "{db_user.role}", "is_active": {str(db_user.is_active).lower()}}}',
        justification=f"Atualização de perfil/status de usuário (UC13) por {current_user.username}",
    ))
    db.commit()
    return db_user


@router.delete("/{user_id}")
def delete_existing_user(
    user_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_active_user)
):
    if not current_user.is_superuser and current_user.id != user_id:
        raise HTTPException(status_code=403, detail="Not enough permissions")
    
    success = delete_user(db, user_id=user_id)
    if not success:
        raise HTTPException(status_code=404, detail="User not found")
    return {"message": "User deleted successfully"}
