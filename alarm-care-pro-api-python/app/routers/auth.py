from datetime import timedelta
from typing import Optional
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session
from ..database import get_db
from ..schemas import Token, User as UserSchema, UserCreate
from ..models import User, AuditLog
from ..auth import authenticate_user, create_access_token, get_current_active_user
from ..crud import create_user, get_user_by_email, get_user_by_username
from ..config import settings

router = APIRouter(prefix="/auth", tags=["authentication"])


@router.post("/register", response_model=UserSchema)
def register(user: UserCreate, db: Session = Depends(get_db)):
    # Check if email already exists
    db_user = get_user_by_email(db, email=user.email)
    if db_user:
        raise HTTPException(
            status_code=400,
            detail="Email already registered"
        )
    
    # Check if username already exists
    db_user = get_user_by_username(db, username=user.username)
    if db_user:
        raise HTTPException(
            status_code=400,
            detail="Username already taken"
        )
    
    # Segurança (Princípio do Menor Privilégio / UC01-A2):
    # Auto-cadastro público nunca pode conceder is_superuser ou privilégios de ADMIN/MEDICO diretamente.
    user.is_superuser = False
    user.role = "ENFERMEIRO"
    user.is_active = True

    new_user = create_user(db=db, user=user)
    db.add(AuditLog(
        user_id=new_user.id,
        action="CREATE",
        target_type="user",
        target_id=new_user.id,
        new_value=f'{{"username": "{new_user.username}", "role": "{new_user.role}"}}',
        justification="Auto-cadastro inicial (UC01-A2)",
    ))
    db.commit()
    return new_user


@router.post("/token", response_model=Token)
def login_for_access_token(form_data: OAuth2PasswordRequestForm = Depends(), db: Session = Depends(get_db)):
    user = authenticate_user(db, form_data.username, form_data.password)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect username or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Conta de usuário desativada (UC01-E2)",
        )
    access_token_expires = timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = create_access_token(
        data={"sub": user.username}, expires_delta=access_token_expires
    )
    # UC01 / RN05: Registrar login para auditoria
    db.add(AuditLog(
        user_id=user.id,
        action="LOGIN",
        target_type="session",
        target_id=user.id,
        justification=f"Acesso autenticado via JWT (Perfil: {getattr(user, 'role', 'MEDICO')})",
    ))
    db.commit()
    return {"access_token": access_token, "token_type": "bearer"}


@router.get("/me", response_model=UserSchema)
def read_users_me(current_user: User = Depends(get_current_active_user)):
    return current_user


@router.post("/logout")
def logout(
    db: Session = Depends(get_db),
    current_user: Optional[User] = Depends(get_current_active_user),
):
    if current_user:
        db.add(AuditLog(
            user_id=current_user.id,
            action="LOGOUT",
            target_type="session",
            target_id=current_user.id,
            justification="Encerramento seguro de sessão pelo profissional (UC02)",
        ))
        db.commit()
    return {"message": "Successfully logged out"}
